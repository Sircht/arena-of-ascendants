using System;
using System.IO;
using System.Linq;
using System.Drawing;
using System.Windows.Forms;
using System.Threading;
using System.Threading.Tasks;
using Ascendants;

// Apenas no executável de testes. Abre a janela real e aciona os controles.
class Shots {
    static Window window;
    static string dir;
    static Button B(string title){return window.Controls.OfType<Button>().First(x=>x.Text.StartsWith(title));}
    static async Task WaitReady(){
        for(int i=0;i<160;i++){
            if(B("Jogar").Visible)return;
            await Task.Delay(80);
        }
        throw new Exception("Janela ocupada");
    }
    static async Task Shot(string name){
        await Task.Delay(280);
        using(var pic=new Bitmap(window.ClientSize.Width,window.ClientSize.Height))
        using(var g=Graphics.FromImage(pic)){
            g.CopyFromScreen(window.PointToScreen(Point.Empty),Point.Empty,pic.Size);
            pic.Save(Path.Combine(dir,name+".png"),System.Drawing.Imaging.ImageFormat.Png);
        }
    }
    public static int Capture(string tmp,string output){
        dir=Path.GetFullPath(output);Directory.CreateDirectory(dir);
        int code=0;
        Application.EnableVisualStyles();
        var pref=new Profile{name="Christopher",library=Path.Combine(tmp,"jogo")};
        var mock=new Mock();
        var lib=new Library(pref.library,mock,()=>false);
        window=new Window(pref,mock);
        window.Shown+=async(s,e)=>{
            try{
                await WaitReady();await Shot("Instalar");
                mock.slow=true; B("Instalar").PerformClick();await Shot("Progresso");
                B("Cancelar").PerformClick();await WaitReady();mock.slow=false;
                B("Instalar").PerformClick();await WaitReady();
                if(!lib.Ready(lib.Current()))throw new Exception("Instalação falhou.");
                await Shot("Inicio");
                B("Notícias").PerformClick();await Shot("Noticias");
                B(pref.name).PerformClick();await Shot("Perfil");
                B("Arquivos").PerformClick();await Shot("Arquivos");
                B("Início").PerformClick();
                File.Delete(lib.FilePath(lib.Current(),Library.Pack));
                B("Reparar").PerformClick();await WaitReady();await Shot("Reparo");
                mock.offline=true; B("Verificar versão").PerformClick();await WaitReady();await Shot("Offline");
                mock.offline=false;mock.r=new Mock(63).r;B("Tentar de novo").PerformClick();await WaitReady();await Shot("Atualizar");
            }catch(Exception ex){Console.Error.WriteLine(ex);code=1;}
            finally{window.Close();}
        };
        Application.Run(window);
        return code;
    }
}
