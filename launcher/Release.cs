using System;
using System.IO;
using System.Net;
using System.Text;
using System.Diagnostics;
using System.Linq;
using System.Threading;
using System.Runtime.Serialization.Json;
using System.Text.RegularExpressions;
using System.Security.Cryptography;

namespace Ascendants {
    // Os nomes em minúsculas correspondem ao JSON da API e do manifesto.
    public class Asset {
        public string name, browser_download_url, digest;
        public long size;
    }
    public class Release {
        public string tag_name, name, body, published_at;
        public bool draft, prerelease;
        public Asset[] assets;
        public int Number() {
            int n;
            var m = Regex.Match(tag_name ?? "", @"\Abuild-([1-9][0-9]*)\z");
            if (!m.Success || !int.TryParse(m.Groups[1].Value,out n))
                throw new InvalidDataException("Versão de lançamento inválida.");
            return n;
        }
        public Asset Find(string filename) {
            return assets.SingleOrDefault(x => x != null && x.name == filename);
        }
        public Release Check() {
            Number();
            if (draft || prerelease || assets == null || Find(GitHub.Zip) == null)
                throw new InvalidDataException("A versão estável não contém o pacote Windows.");
            foreach (var key in new [] {GitHub.Zip, GitHub.Manifest, GitHub.Sum}) {
                var a = Find(key);
                if (a == null) continue;
                if (a.size <= 0 || a.size > (key == GitHub.Zip ? 2147483648L : 65536L) ||
                    a.browser_download_url != GitHub.Download + tag_name + "/" + key)
                    throw new InvalidDataException("Origem ou tamanho de arquivo inválido.");
                GitHub.Digest(a);
            }
            return this;
        }
    }
    public static class Json {
        public static T Read<T>(byte[] data) {
            using(var s = new MemoryStream(data))
                return (T)new DataContractJsonSerializer(typeof(T)).ReadObject(s);
        }
        public static byte[] Write<T>(T value) {
            using(var s = new MemoryStream()) {
                new DataContractJsonSerializer(typeof(T)).WriteObject(s,value);
                return s.ToArray();
            }
        }
    }
    public class Transfer {
        public string Phase;
        public long Done, Total;
        public double Rate;
        public Transfer(string phase, long done=0, long total=0, double rate=0) {
            Phase=phase; Done=done; Total=total; Rate=rate;
        }
    }
    public interface ISource {
        void Get(string url, Stream output, long limit, Action<Transfer> report, CancellationToken cancel);
    }
    public class GithubHttp : ISource {
        static bool Allowed(Uri u) {
            if (u.Scheme!="https" || !u.IsDefaultPort || u.UserInfo.Length!=0) return false;
            return u.Host=="api.github.com" || u.Host=="github.com" ||
                u.Host=="release-assets.githubusercontent.com" || u.Host=="objects.githubusercontent.com";
        }
        public static string Error(int code) {
            if (code==403 || code==429) return "Limite ou restrição do GitHub. Aguarde e tente novamente.";
            if (code==404) return "Versão indisponível no GitHub. Verifique novamente.";
            return "GitHub indisponível (HTTP "+code+"). Tente novamente.";
        }
        public void Get(string url, Stream output, long limit, Action<Transfer> report, CancellationToken cancel) {
            var u = new Uri(url);
            for(int i=0;i<5;i++) {
                cancel.ThrowIfCancellationRequested();
                if(!Allowed(u)) throw new InvalidDataException("Redirecionamento fora do GitHub.");
                var req = (HttpWebRequest)WebRequest.Create(u);
                req.UserAgent="AscendantsLauncher/1.0";
                req.AllowAutoRedirect=false;
                req.Timeout=25000; req.ReadWriteTimeout=35000;
                using(cancel.Register(req.Abort)) {
                    try {
                        using(var r=(HttpWebResponse)req.GetResponse()) {
                            int code=(int)r.StatusCode;
                            if(code>=300 && code<400) {
                                u=new Uri(u,r.Headers["Location"]); continue;
                            }
                            if(code!=200 || r.ContentLength>limit)
                                throw new InvalidDataException("Resposta inesperada do GitHub.");
                            using(var input=r.GetResponseStream())
                                Pump(input,output,limit,report,cancel);
                            return;
                        }
                    } catch(WebException ex) {
                        cancel.ThrowIfCancellationRequested();
                        using(var res=ex.Response as HttpWebResponse) {
                            if(res!=null) throw new InvalidDataException(Error((int)res.StatusCode));
                        }
                        throw new WebException("Sem conexão ou transferência interrompida. Tente novamente.",ex);
                    }
                }
            }
            throw new InvalidDataException("Muitos redirecionamentos do GitHub.");
        }
        public static void Pump(Stream input, Stream output, long limit, Action<Transfer> report, CancellationToken token) {
            var clock=Stopwatch.StartNew(); long total=0, last=-200;
            var buf=new byte[131072];
            int n;
            while((n=input.Read(buf,0,buf.Length))!=0) {
                token.ThrowIfCancellationRequested();
                if((total+=n)>limit) throw new InvalidDataException("Tamanho acima do permitido.");
                output.Write(buf,0,n);
                long ms=clock.ElapsedMilliseconds;
                if(report!=null && (ms-last>=120 || total==limit)) {
                    report(new Transfer("Baixando",total,limit,total*1000.0/Math.Max(1,ms)));
                    last=ms;
                }
            }
        }
    }
    public static class GitHub {
        public const string Repo="Sircht/arena-of-ascendants";
        public const string Latest="https://api.github.com/repos/"+Repo+"/releases/latest";
        public const string Download="https://github.com/"+Repo+"/releases/download/";
        public const string Zip="ArenaOfAscendants-windows.zip", Sum=Zip+".sha256", Manifest="ArenaOfAscendants-windows.manifest.json";
        public static string Digest(Asset a) {
            if(string.IsNullOrEmpty(a.digest)) return null;
            if(!Regex.IsMatch(a.digest,@"\Asha256:[0-9a-fA-F]{64}\z"))
                throw new InvalidDataException("SHA-256 inválido na API.");
            return a.digest.Substring(7).ToLowerInvariant();
        }
        public static string Hash(Stream input) {
            using(var hash=SHA256.Create()) return BitConverter.ToString(hash.ComputeHash(input)).Replace("-","").ToLowerInvariant();
        }
        public static string Hash(string path) { using(var f=File.OpenRead(path)) return Hash(f); }
        public static void Verify(string expected, string actual) {
            if(string.IsNullOrEmpty(expected) || expected!=actual)
                throw new InvalidDataException("SHA-256 divergente. Arquivo rejeitado.");
        }
        public static byte[] Small(ISource http, Asset a, CancellationToken token) {
            using(var s=new MemoryStream()) {
                http.Get(a.browser_download_url,s,a.size,null,token);
                if(s.Length!=a.size) throw new InvalidDataException("Transferência interrompida.");
                s.Position=0;
                if(Digest(a)!=null) Verify(Digest(a),Hash(s));
                return s.ToArray();
            }
        }
        public static Release Fetch(ISource http, CancellationToken token) {
            using(var s=new MemoryStream()) {
                http.Get(Latest,s,2097152,null,token);
                return Json.Read<Release>(s.ToArray()).Check();
            }
        }
        public static string Expected(Release r, ISource http, CancellationToken token) {
            string expected=Digest(r.Find(Zip));
            Asset side=r.Find(Sum);
            if(side!=null) {
                string line=Encoding.ASCII.GetString(Small(http,side,token)).Trim();
                var match=Regex.Match(line,@"\A([a-fA-F0-9]{64})(?:[ \t]+\*?ArenaOfAscendants-windows\.zip)?\z");
                if(!match.Success) throw new InvalidDataException("Arquivo SHA-256 inválido.");
                string value=match.Groups[1].Value.ToLowerInvariant();
                if(expected!=null) Verify(expected,value);
                expected=value;
            }
            if(expected==null) throw new InvalidDataException("Release sem SHA-256. Instalação bloqueada.");
            return expected;
        }
    }
}
