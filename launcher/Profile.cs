using System;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using System.Diagnostics;
using System.Threading;

namespace Ascendants {
    public class Profile {
        public string name="", library;
        public static readonly string Home=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"AscendantsLauncher");
        public static readonly string Saves=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData),"Godot","app_userdata","Arena of Ascendants");
        public static readonly string Config=Path.Combine(Home,"perfil.json"), News=Path.Combine(Home,"noticias.json");
        static readonly string[] Reserved={"admin","administrador","moderador","gm","sistema","bot","voce","you"};
        public static bool Valid(string text) {
            return Regex.IsMatch(text??"", @"\A[\p{L}0-9_-]{3,16}\z") && !Reserved.Contains(text.ToLowerInvariant());
        }
        public static Profile Load(string path) {
            var profile=File.Exists(path)?Json.Read<Profile>(File.ReadAllBytes(path)):new Profile();
            if(!Valid(profile.name))profile.name="";
            if(String.IsNullOrEmpty(profile.library))profile.library=Path.Combine(Home,"Game");
            if(!Path.IsPathRooted(profile.library) || profile.library.StartsWith(@"\\"))
                throw new InvalidDataException("Selecione uma pasta local.");
            return profile;
        }
        public void Save(string path) {
            if(name!="" && !Valid(name))throw new InvalidDataException("Nome inválido ou reservado.");
            Safe.Save(path,Json.Write(this));
        }
        public static Release Cached(string path) {
            try {return Json.Read<Release>(File.ReadAllBytes(path)).Check();}
            catch(Exception){return null;}
        }
        // Compatibilidade com build-62. O ConfigFile do Godot mantém last_user em [meta].
        // Modifica só essa entrada, sem recodificar seções, alterar tokens ou gravar cópia de credenciais.
        public static void Prefill(string path,string player) {
            if(!Valid(player))throw new InvalidDataException("Nome inválido.");
            Safe.Plain(path);
            var utf=new UTF8Encoding(false,true);
            string old=File.Exists(path)?utf.GetString(File.ReadAllBytes(path)):"";
            string b=old.StartsWith("\ufeff",StringComparison.Ordinal)?"\ufeff":"";
            var lines=Regex.Split(old.Substring(b.Length),"(?<=\n)").ToList();
            string nl=old.Contains("\r\n")?"\r\n":"\n", line="last_user=\""+player+"\"";
            int meta=lines.FindIndex(l=>l.Trim()=="[meta]");
            if(meta<0) {
                if(old.Trim().Length!=0 && !lines.Any(l=>l.TrimStart().StartsWith("[")))
                    throw new InvalidDataException("Formato das contas desconhecido. Abra o jogo pela pasta.");
                lines.Add(nl+"[meta]"+nl+line+nl);
            } else {
                int i=meta+1;
                while(i<lines.Count && !lines[i].TrimStart().StartsWith("[") &&
                      !Regex.IsMatch(lines[i],@"^\s*last_user\s*=")) i++;
                if(i<lines.Count && Regex.IsMatch(lines[i],@"^\s*last_user\s*="))lines[i]=line+nl;
                else lines.Insert(meta+1,nl+line+nl);
            }
            string result=b+string.Concat(lines);
            if(result!=old) Safe.Save(path,utf.GetBytes(result));
        }
        public static ProcessStartInfo StartInfo(Library lib, Receipt game, string player,string saveDir) {
            lib.Idle();
            if(!Valid(player))throw new InvalidDataException("Defina um nome de jogador.");
            if(!lib.Ready(game))throw new InvalidDataException("Instalação incompleta. Use Reparar.");
            if(game.build<=62 && !game.launcher_name) Prefill(Path.Combine(saveDir,"accounts.cfg"),player);
            return new ProcessStartInfo(lib.FilePath(game,Library.Exe),
                game.launcher_name ? "-- --launcher-name="+player : "") {
                WorkingDirectory=lib.Folder(game),UseShellExecute=false
            };
        }
        public static void Uninstall(bool keep) {
            var p=Load(Config);
            var lib=new Library(p.library,new GithubHttp(),Library.Running);
            lib.RemoveGame();
            if(keep)return;
            // Remove somente os dados conhecidos. Nenhum diretório arbitrário é apagado.
            Safe.Plain(Saves); Safe.Plain(Home);
            foreach(string file in new[]{"accounts.cfg","mercado.cfg","filtro_pixel.cfg","ambiente_arena.cfg"}) {
                string path=Path.Combine(Saves,file);
                if(File.Exists(path))File.Delete(path);
            }
            foreach(string path in new[]{Config,News})if(File.Exists(path))File.Delete(path);
        }
    }
}
