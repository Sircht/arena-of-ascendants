using System;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Diagnostics;
using System.Threading;
using System.Text.RegularExpressions;
using System.Collections.Generic;

namespace Ascendants {
    public class Item {
        public string name, sha256;
        public long size;
    }
    public class Receipt {
        public int build;
        public long download_size;
        public string slot, zip_sha256;
        public bool launcher_name;
        public Item[] files;

        public Receipt Check(bool local) {
            if (build<1 || !HashOk(zip_sha256) || files==null || files.Length!=Library.Names.Length ||
                (local && !Regex.IsMatch(slot??"", @"\Av[0-9a-f]{32}\z")))
                throw new InvalidDataException("Manifesto inválido.");
            foreach (string name in Library.Names) {
                var f=files.SingleOrDefault(x=>x!=null && x.name==name);
                if(f==null || f.size<1 || f.size>Library.Limit || !HashOk(f.sha256))
                    throw new InvalidDataException("Arquivo inválido no manifesto.");
            }
            return this;
        }
        static bool HashOk(string s) { return Regex.IsMatch(s??"", @"\A[0-9a-f]{64}\z"); }
    }
    public static class Safe {
        public static void Plain(string path) {
            if((File.Exists(path)||Directory.Exists(path)) && (File.GetAttributes(path)&FileAttributes.ReparsePoint)!=0)
                throw new InvalidDataException("Escolha uma pasta local sem links ou junções.");
        }
        public static void Save(string path, byte[] bytes, string backup=null) {
            string dir=Path.GetDirectoryName(path);
            Directory.CreateDirectory(dir);
            Plain(dir); Plain(path);
            if(backup!=null) Plain(backup);
            string tmp=path+"."+Guid.NewGuid().ToString("N")+".tmp";
            try {
                using(var s=new FileStream(tmp,FileMode.CreateNew,FileAccess.Write,FileShare.None)) {
                    s.Write(bytes,0,bytes.Length); s.Flush(true);
                }
                if(File.Exists(path)) File.Replace(tmp,path,backup);
                else File.Move(tmp,path);
            } finally { if(File.Exists(tmp)) File.Delete(tmp); }
        }
    }
    public class Library {
        public const string Exe="Arena of Ascendants.exe", Pack="Arena of Ascendants.pck";
        public static readonly string[] Names={Exe,Pack};
        public const long Limit=2147483648L;
        public readonly string Root;
        readonly ISource source;
        readonly Func<bool> running;
        readonly string active, previous;
        public Library(string root,ISource source,Func<bool> running) {
            Root=Path.GetFullPath(root);
            Safe.Plain(Root);
            this.source=source; this.running=running;
            active=Path.Combine(Root,"active.json");
            previous=Path.Combine(Root,"previous.json");
        }
        public static bool Running() {
            var found=Process.GetProcessesByName(Path.GetFileNameWithoutExtension(Exe));
            foreach(var p in found) p.Dispose();
            return found.Length>0;
        }
        public void Idle() {
            if(running()) throw new InvalidOperationException("Feche Arena of Ascendants e tente novamente.");
        }
        public string Folder(Receipt r) {
            var path=Path.Combine(Root,r.Check(true).slot);
            Safe.Plain(path); return path;
        }
        public string FilePath(Receipt r,string name) {
            var path=Path.Combine(Folder(r),name);
            Safe.Plain(path); return path;
        }
        Receipt Read(string path) {
            Safe.Plain(path);
            return Json.Read<Receipt>(File.ReadAllBytes(path)).Check(true);
        }
        public Receipt Current() {
            if(!File.Exists(active) && !File.Exists(previous)) return null;
            try {return Read(active);}
            catch(Exception) {
                if(!File.Exists(previous)) throw new InvalidDataException("Registro local inválido. Selecione outra pasta ou reinstale.");
                return Read(previous);
            }
        }
        public bool Ready(Receipt r) {
            return r!=null && Names.All(n=>File.Exists(FilePath(r,n)));
        }
        public string[] Damaged(Receipt r, CancellationToken cancel) {
            var bad=new List<string>();
            foreach(var i in r.files) {
                cancel.ThrowIfCancellationRequested();
                string path=FilePath(r,i.name);
                if(!File.Exists(path) || new FileInfo(path).Length!=i.size || GitHub.Hash(path)!=i.sha256)
                    bad.Add(i.name);
            }
            return bad.ToArray();
        }
        static void CleanFolder(string path) {
            if(!Directory.Exists(path))return;
            Safe.Plain(path);
            foreach(var n in Names) File.Delete(Path.Combine(path,n));
            if(!Directory.EnumerateFileSystemEntries(path).Any()) Directory.Delete(path);
        }
        public void Rollback() {
            Idle();
            var prior=Read(previous);
            if(Damaged(prior,CancellationToken.None).Length!=0)
                throw new InvalidDataException("A cópia anterior não está íntegra.");
            Safe.Save(active,Json.Write(prior),previous);
        }
        public bool HasBackup {get{return File.Exists(previous);}}
        public static void CheckZip(ZipArchive archive) {
            // Lista fechada na raiz. Nunca usamos um caminho do ZIP como destino.
            var allowed=new HashSet<string>(Names,StringComparer.Ordinal);
            foreach(var e in archive.Entries) {
                int type=(e.ExternalAttributes>>16)&0xf000;
                if(!allowed.Remove(e.FullName) || (type!=0 && type!=0x8000) ||
                    (e.ExternalAttributes & 0x410)!=0 || e.Length<1 || e.Length>Limit)
                    throw new InvalidDataException("ZIP inseguro, duplicado ou fora do formato.");
            }
            if(allowed.Count!=0) throw new InvalidDataException("ZIP incompleto. O jogo precisa de EXE e PCK.");
        }
        string Cache(string hash) {return Path.Combine(Root,hash+".zip");}
        string Archive(Release release,string hash,Action<Transfer> show,CancellationToken cancel) {
            string cache=Cache(hash);
            Safe.Plain(cache);
            if(File.Exists(cache) && GitHub.Hash(cache)==hash) return cache;
            string tmp=Path.Combine(Root,Guid.NewGuid().ToString("N")+".part");
            try {
                long size=release!=null ? release.Find(GitHub.Zip).size : Current().download_size;
                if(size<1 || size>Limit) throw new InvalidDataException("Tamanho de pacote inválido.");
                string url=release!=null ? release.Find(GitHub.Zip).browser_download_url :
                    GitHub.Download+"build-"+Current().build+"/"+GitHub.Zip;
                using(var s=new FileStream(tmp,FileMode.CreateNew,FileAccess.Write,FileShare.None)) {
                    source.Get(url,s,size,show,cancel);
                    if(size!=s.Length)throw new InvalidDataException("Download interrompido. Tente novamente.");
                    s.Flush(true);
                }
                cancel.ThrowIfCancellationRequested();
                show(new Transfer("Validando SHA-256"));
                GitHub.Verify(hash,GitHub.Hash(tmp));
                if(File.Exists(cache)) File.Replace(tmp,cache,null);
                else File.Move(tmp,cache);
                return cache;
            } finally {if(File.Exists(tmp)) File.Delete(tmp);}
        }
        public string Install(Release release,Action<Transfer> show,CancellationToken cancel) {
            Idle(); release.Check();
            cancel.ThrowIfCancellationRequested();
            var cur=Current();
            if(cur!=null && release.Number()<cur.build) throw new InvalidOperationException("Versão mais antiga que a instalada.");
            Directory.CreateDirectory(Root);
            var hash=GitHub.Expected(release,source,cancel);
            var asset=release.Find(GitHub.Manifest);
            Receipt manifest=null;
            if(asset!=null) {
                manifest=Json.Read<Receipt>(GitHub.Small(source,asset,cancel)).Check(false);
                if(manifest.build!=release.Number())throw new InvalidDataException("Manifesto de outra versão.");
                GitHub.Verify(hash,manifest.zip_sha256);
            }
            var zip=Archive(release,hash,show,cancel);
            Stage(zip,release.Number(),hash,manifest,null,Names,show,cancel);
            return "Instalação concluída.";
        }
        public string Repair(Action<Transfer> show,CancellationToken cancel) {
            Idle();
            var cur=Current();
            if(cur==null)throw new InvalidOperationException("Instale o jogo antes de reparar.");
            show(new Transfer("Verificando os arquivos"));
            var bad=Damaged(cur,cancel);
            if(bad.Length==0) return "Arquivos íntegros. Nenhuma alteração.";
            show(new Transfer("Restaurando "+String.Join(", ",bad)));
            var zip=Archive(null,cur.zip_sha256,show,cancel);
            Stage(zip,cur.build,cur.zip_sha256,cur,cur,bad,show,cancel);
            return "Reparo concluído • "+String.Join(", ",bad);
        }
        void Stage(string zip,int number,string hash,Receipt manifest,Receipt old,string[] replace,
                   Action<Transfer> show,CancellationToken cancel) {
            var next=new Receipt {build=number,download_size=new FileInfo(zip).Length,slot="v"+Guid.NewGuid().ToString("N"),zip_sha256=hash,
                launcher_name=manifest!=null && manifest.launcher_name,files=new Item[Names.Length]};
            string dir=Path.Combine(Root,next.slot);
            Directory.CreateDirectory(dir);
            bool committed=false;
            try {
                // Abre com compartilhamento somente para leitura até concluir a extração.
                using(var stream=File.OpenRead(zip)) {
                    GitHub.Verify(hash,GitHub.Hash(stream)); stream.Position=0;
                    using(var archive=new ZipArchive(stream,ZipArchiveMode.Read)) {
                        CheckZip(archive);
                        for(int i=0;i<Names.Length;i++) {
                            cancel.ThrowIfCancellationRequested();
                            string n=Names[i], path=Path.Combine(dir,n);
                            var entry=archive.GetEntry(n);
                            bool restore=replace.Contains(n);
                            show(new Transfer(restore ? "Extraindo "+n : "Preservando "+n,i,Names.Length));
                            if(!restore) File.Copy(FilePath(old,n),path);
                            else using(var input=entry.Open())
                                using(var output=new FileStream(path,FileMode.CreateNew))
                                    GithubHttp.Pump(input,output,entry.Length,null,cancel);
                            var file=next.files[i]=new Item {name=n,sha256=GitHub.Hash(path),size=new FileInfo(path).Length};
                            if(file.size!=entry.Length) throw new InvalidDataException("Extração incompleta.");
                            if(manifest!=null) {
                                var expected=manifest.files.Single(f=>f.name==n);
                                GitHub.Verify(expected.sha256,file.sha256);
                                if(expected.size!=file.size) throw new InvalidDataException("Tamanho inconsistente.");
                            }
                        }
                    }
                }
                Receipt obsolete=null;
                if(HasBackup) try{obsolete=Read(previous);}catch(Exception){/* cópia inválida fica intacta */}
                show(new Transfer("Ativando versão"));
                cancel.ThrowIfCancellationRequested(); Idle();
                // Um único replace no mesmo volume troca a versão visível e mantém a anterior.
                Safe.Save(active,Json.Write(next.Check(true)),previous);
                committed=true;
                if(obsolete!=null) try {
                    var keep=Read(previous);
                    if(obsolete.slot!=keep.slot && obsolete.slot!=next.slot) CleanFolder(Folder(obsolete));
                    if(obsolete.zip_sha256!=next.zip_sha256 && obsolete.zip_sha256!=keep.zip_sha256)
                        File.Delete(Cache(obsolete.zip_sha256));
                } catch(Exception) { /* Falha de limpeza não invalida uma instalação publicada. */ }
            } finally {if(!committed)CleanFolder(dir);}
        }
        public void RemoveGame() {
            Idle();
            foreach(string path in new[]{previous,active}) {
                if(!File.Exists(path)) continue;
                var r=Read(path);
                CleanFolder(Folder(r));
                File.Delete(Cache(r.zip_sha256));
                File.Delete(path);
            }
        }
    }
}
