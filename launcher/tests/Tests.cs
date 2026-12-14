using Ascendants;
using System;
using System.Drawing;
using System.IO;
using System.IO.Compression;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using System.Collections.Generic;
using System.Linq;
using System.Windows.Forms;
using System.Net;

public class Mock : ISource {
    public Release r;
    public Dictionary<string,byte[]> entries=new Dictionary<string,byte[]>();
    public bool offline,slow,broken;
    public int downloads;
    public static byte[] Bytes(string s){return Encoding.UTF8.GetBytes(s);}
    public static string Sha(byte[] b){using(var s=new MemoryStream(b))return GitHub.Hash(s);}
    public static byte[] Zip(params string[] names) {
        using(var m=new MemoryStream()){
            using(var z=new ZipArchive(m,ZipArchiveMode.Create,true)){
                foreach(var n in names) {
                    var entry=z.CreateEntry(n);
                    entry.LastWriteTime=new DateTimeOffset(2026,1,1,0,0,0,TimeSpan.Zero);
                    using(var s=entry.Open()){
                        var b=Bytes(n+" dados do teste");s.Write(b,0,b.Length);
                    }
                }
            }
            return m.ToArray();
        }
    }
    public Asset Add(string name,byte[] data){
        string url=GitHub.Download+r.tag_name+"/"+name;
        entries[url]=data;
        var a=new Asset{name=name,browser_download_url=url,size=data.Length,digest="sha256:"+Sha(data)};
        r.assets=r.assets.Concat(new[]{a}).ToArray();return a;
    }
    public Mock(int build=62){
        r=new Release{tag_name="build-"+build, name="Arena of Ascendants (Windows) #"+build,
            body="Câmera a 60° e nova distância na arena.\n\nCaos 1v1 na sala de rede, lista de salas LAN e Radmin e público nas arquibancadas.\n\nBaixe o pacote Windows pela página inicial do launcher.",
            assets=new Asset[0]};
        Add(GitHub.Zip,Zip(Library.Names));
    }
    public void Get(string url,Stream output,long limit,Action<Transfer> report,CancellationToken t){
        if(offline)throw new WebException("Sem conexão. As notícias salvas continuam disponíveis.");
        if(url==GitHub.Latest){var json=Json.Write(r);output.Write(json,0,json.Length);return;}
        downloads++;
        if(slow){
            report(new Transfer("Baixando",79241090,192509409,9437184));
            while(!t.IsCancellationRequested)Thread.Sleep(25);
            t.ThrowIfCancellationRequested();
        }
        var b=entries[url];output.Write(b,0,broken?b.Length/2:b.Length);
    }
}

class Tests {
    static int total;
    static string temp;
    static CancellationToken t=CancellationToken.None;
    static Action<Transfer> noop=p=>{};
    static void Ok(bool value,string label){
        if(!value)throw new Exception("FALHOU "+label);
        Console.WriteLine("OK  "+label);total++;
    }
    static void Reject(Action a,string label){
        try{a();}catch(InvalidDataException){Ok(true,label);return;}
        throw new Exception("Aceitou "+label);
    }
    static void Online(){
        ServicePointManager.SecurityProtocol=SecurityProtocolType.Tls12;
        var client=new GithubHttp();
        var r=GitHub.Fetch(client,t);
        Console.WriteLine(r.tag_name+" "+r.Find(GitHub.Zip).digest);
        var lib=new Library(temp,client,()=>false);
        var totalReceived=0L;
        lib.Install(r,p=>{
            if(p.Phase=="Baixando")totalReceived=p.Done;
            else Console.WriteLine(p.Phase);
        },t);
        Ok(totalReceived==r.Find(GitHub.Zip).size,"download oficial com "+totalReceived+" bytes");
        var active=lib.Current();
        foreach(var f in active.files)Console.WriteLine(f.name+" "+f.size+" "+f.sha256);
        Ok(lib.Damaged(active,t).Length==0,"hashes após instalação real");
        File.WriteAllText(lib.FilePath(active,Library.Pack),"teste de recuperação");
        var offline=new Library(temp,new Mock{offline=true},()=>false);
        Ok(offline.Repair(noop,t).Contains(Library.Pack),"reparo do PCK pelo ZIP em cache sem rede");
        Ok(offline.Damaged(offline.Current(),t).Length==0,"integridade pós-reparo");
    }
    static void Run(){
        var mock=new Mock();var r=GitHub.Fetch(mock,t);
        Ok(r.Number()==62 && r.Find(GitHub.Zip).size>0,"API e asset reais no formato de build-62");
        Ok(new Mock(100).r.Number()>new Mock(99).r.Number(),"ordem numérica 100 > 99");
        Reject(()=>new Release{tag_name="build-62x"}.Number(),"tag malformada");
        var evil=new Mock();evil.r.assets[0].browser_download_url="https://example.org/mal.zip";
        Reject(()=>evil.r.Check(),"origem externa");
        var missing=new Mock();missing.r.assets=new Asset[0];Reject(()=>missing.r.Check(),"sem ZIP");
        var badDigest=new Mock();badDigest.r.assets[0].digest=null;
        Reject(()=>GitHub.Expected(badDigest.r,badDigest,t),"sem hash");
        badDigest.Add(GitHub.Sum,Mock.Bytes(mock.r.assets[0].digest.Substring(7)+"  "+GitHub.Zip+"\n"));
        Ok(GitHub.Expected(badDigest.r,badDigest,t)==mock.r.assets[0].digest.Substring(7),"SHA lateral");
        using(var ms=new MemoryStream()){var data=Mock.Zip(Library.Names);ms.Write(data,0,data.Length);ms.Position=0;
            using(var zipEdit=new ZipArchive(ms,ZipArchiveMode.Update,true))
                zipEdit.Entries[0].ExternalAttributes=unchecked((int)0xa1ff0000);
            ms.Position=0;
            using(var zipRead=new ZipArchive(ms))Reject(()=>Library.CheckZip(zipRead),"symlink mesmo com nome válido");
        }
        var a=new Mock();a.Add(GitHub.Sum,Mock.Bytes(new string('0',64)));
        Reject(()=>GitHub.Expected(a.r,a,t),"hash lateral conflita com API");
        foreach(var bad in new[]{"../teste","/absoluto",@"C:\tmp\x",@"..\x","teste:ads","CON",Library.Exe,"Arena of Ascendants.EXE","sub/a"}) {
            using(var testStream=new MemoryStream(Mock.Zip(Library.Exe,Library.Pack,bad)))
            using(var z=new ZipArchive(testStream))Reject(()=>Library.CheckZip(z),"ZIP rejeitado "+bad);
        }
        var root=Path.Combine(temp,"jogo");
        bool running=false;
        var lib=new Library(root,mock,()=>running);
        var dir=Path.Combine(temp,"saves");Directory.CreateDirectory(dir);
        var cfg=Path.Combine(dir,"accounts.cfg");
        var original="[meta]\nlast_user=\"Antigo\"\nzoom=0.8\n[u_antigo]\nxp=100\n";
        File.WriteAllText(cfg,original);
        lib.Install(r,noop,t);
        var first=lib.Current();
        Ok(lib.Ready(first)&&lib.Damaged(first,t).Length==0,"instalação e manifesto local sem manifesto remoto");
        Ok(File.ReadAllText(cfg)==original,"dados preservados na instalação");
        var info=Profile.StartInfo(lib,first,"Nova_62",dir);
        Ok(File.ReadAllText(cfg)==original.Replace("Antigo","Nova_62") && info.Arguments=="","last_user sem alteração do progresso");
        var saved=File.ReadAllText(cfg);
        var profile=new Profile{name="Lyra_62",library=root};
        string path=Path.Combine(temp,"config.json");profile.Save(path);
        Ok(Profile.Load(path).name=="Lyra_62" && Profile.Load(path).library==root,"persistência de nome e pasta");
        Ok(Profile.Valid("Águia-7")&&!Profile.Valid("abc def")&&!Profile.Valid("GM_#")&&!Profile.Valid("Admin")&&!Profile.Valid("ab")&&!Profile.Valid("12345678901234567"),"validação equivalente à do jogo");
        Safe.Save(Path.Combine(temp,"news.json"),Json.Write(r));
        mock.offline=true;
        try{GitHub.Fetch(mock,t);throw new Exception();}catch(WebException){Ok(Profile.Cached(Path.Combine(temp,"news.json")).Number()==62,"offline com cache");}
        Ok(GithubHttp.Error(429).Contains("Limite") && GithubHttp.Error(403).Contains("Limite"),"rate limit");
        var pack=lib.FilePath(first,Library.Pack);
        File.WriteAllText(pack,"quebrou");
        Ok(lib.Damaged(first,t).SequenceEqual(new[]{Library.Pack}),"arquivo corrompido detectado");
        Ok(lib.Repair(noop,t).Contains(Library.Pack)&&lib.Damaged(lib.Current(),t).Length==0&&mock.downloads==1,"reparo seletivo pelo cache offline");
        File.Delete(lib.FilePath(lib.Current(),Library.Exe));
        Ok(lib.Repair(noop,t).Contains(Library.Exe)&&lib.Ready(lib.Current()),"reparo de EXE em falta");
        var missingCache=Path.Combine(root,first.zip_sha256+".zip");
        File.Delete(missingCache); File.Delete(lib.FilePath(lib.Current(),Library.Pack));
        mock.offline=false;
        lib.Repair(noop,t); Ok(mock.downloads==2,"reparo busca o ZIP da versão instalada");
        running=true;
        try{lib.Repair(noop,t);throw new Exception();}catch(InvalidOperationException){Ok(true,"reparo bloqueado em execução");}
        try{lib.Install(r,noop,t);throw new Exception();}catch(InvalidOperationException){Ok(true,"atualização bloqueada em execução");}
        running=false;
        string oldslot=lib.Current().slot;
        string pkg=Path.Combine(root,first.zip_sha256+".zip");
        File.WriteAllText(pkg,"cache ruim");
        File.Delete(lib.FilePath(lib.Current(),Library.Pack));
        mock.offline=true;
        try{lib.Repair(noop,t);throw new Exception();}catch(WebException){
            Ok(lib.Current().slot==oldslot,"cache corrompido recusado sem trocar a versão");
        }
        mock.offline=false;
        lib.Repair(noop,t);
        oldslot=lib.Current().slot;
        Ok(lib.Damaged(lib.Current(),t).Length==0,"cache corrompido baixado novamente");
        var cancel=new CancellationTokenSource();
        var stream=new MemoryStream(new byte[524288]);
        try{GithubHttp.Pump(stream,new MemoryStream(),stream.Length,p=>cancel.Cancel(),cancel.Token);throw new Exception();}
        catch(OperationCanceledException){Ok(true,"interrupção durante a transferência");}
        var next=new Mock(63);
        var update=new Library(root,next,()=>running);
        var m=new Receipt{build=63,files=first.files,launcher_name=true,zip_sha256=first.zip_sha256};
        next.Add(GitHub.Manifest,Json.Write(m));
        File.Delete(missingCache);
        next.broken=true;
        Reject(()=>update.Install(next.r,noop,t),"transferência interrompida");
        next.broken=false;
        var zip=next.r.Find(GitHub.Zip);string correct=zip.digest;zip.digest="sha256:"+new string('a',64);
        next.r.assets=new[]{zip};
        Reject(()=>update.Install(next.r,noop,t),"SHA-256 inválido");
        zip.digest=correct;
        var originalHash=m.files[0].sha256;m.files[0].sha256=new string('1',64);
        next.Add(GitHub.Manifest,Json.Write(m));
        Reject(()=>update.Install(next.r,noop,t),"hash de arquivo divergente");
        m.files[0].sha256=originalHash;next.r.assets=new[]{zip};next.Add(GitHub.Manifest,Json.Write(m));
        var cts=new CancellationTokenSource();
        try{update.Install(next.r,p=>{if(p.Phase.Contains("Extraindo"))cts.Cancel();},cts.Token);throw new Exception();}
        catch(OperationCanceledException){Ok(true,"cancelamento na extração");}
        try{update.Install(next.r,p=>{if(p.Phase=="Ativando versão")running=true;},t);throw new Exception();}
        catch(InvalidOperationException){running=false;}
        Ok(lib.Current().slot==oldslot && !Directory.GetFiles(root,"*.part").Any(),"falha antes da ativação mantém versão anterior");
        update.Install(next.r,noop,t);
        Ok(update.Current().build==63 && update.HasBackup,"troca atômica para build 63");
        var launch=Profile.StartInfo(lib,lib.Current(),"Lyra_62",dir);
        Ok(launch.Arguments=="-- --launcher-name=Lyra_62" && File.ReadAllText(cfg)==saved,"nome por argumento sem editar saves");
        lib.Rollback();
        Ok(lib.Current().slot==oldslot && lib.Current().build==62,"rollback para build 62");
        File.WriteAllText(Path.Combine(root,"nao-remover.txt"),"meu arquivo");
        lib.RemoveGame();
        Ok(File.ReadAllText(cfg)==saved && File.Exists(Path.Combine(root,"nao-remover.txt")),"desinstalação preserva saves e arquivos estranhos");
        Console.WriteLine(total+" verificações passaram");
    }
    [STAThread] static int Main(string[] args){
        temp=Path.Combine(Path.GetTempPath(),"AscendantsTest-"+Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(temp);
        try{
            if(args.Length==1 && args[0]=="--github"){Online();return 0;}
            if(args.Length==2 && args[0]=="--shots")return Shots.Capture(temp,args[1]);
            Run();return 0;
        }catch(Exception ex){Console.Error.WriteLine(ex);return 1;}
        finally{Directory.Delete(temp,true);}
    }
}
