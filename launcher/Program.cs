using System;
using System.Drawing;
using System.IO;
using System.Net;
using System.Reflection;
using System.Threading;
using System.Windows.Forms;
[assembly: AssemblyVersion("1.0.0.0")]
[assembly: AssemblyFileVersion("1.0.0.0")]
[assembly: AssemblyTitle("Arena of Ascendants Launcher")]
[assembly: AssemblyDescription("Instalador e gerenciador de Arena of Ascendants")]
[assembly: AssemblyCompany("Sircht")]
[assembly: AssemblyProduct("Arena of Ascendants")]
[assembly: AssemblyCopyright("Arena of Ascendants · 2026")]

namespace Ascendants {
    public static class Program {
        [STAThread]
        public static int Main(string[] args) {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            ServicePointManager.SecurityProtocol=SecurityProtocolType.Tls12;
            bool first;
            using(var mutex=new Mutex(true,@"Local\Sircht.ArenaOfAscendants.Launcher",out first)) {
                if(!first) {
                    MessageBox.Show("O launcher já está aberto. Feche a outra janela antes de continuar.");
                    return 1;
                }
                try {
                    if(args.Length==1 && (args[0]=="--remove-game" || args[0]=="--remove-data")) {
                        bool keep=args[0]=="--remove-game";
                        if(!keep && MessageBox.Show("Apagar as contas locais, o progresso e as configurações deste usuário? A exclusão é permanente.","Confirmar exclusão",MessageBoxButtons.YesNo,MessageBoxIcon.Warning,MessageBoxDefaultButton.Button2)!=DialogResult.Yes)
                            keep=true;
                        Profile.Uninstall(keep);return 0;
                    }
                    Application.Run(new Window(Profile.Load(Profile.Config),new GithubHttp()));
                    return 0;
                } catch(Exception ex) {
                    MessageBox.Show(ex.Message,"Arena of Ascendants",MessageBoxButtons.OK,MessageBoxIcon.Error);return 1;
                }
            }
        }
    }
}
