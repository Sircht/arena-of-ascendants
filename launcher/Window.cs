using System;
using System.IO;
using System.Threading;
using System.Threading.Tasks;
using System.Diagnostics;
using System.Net;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;
using System.Reflection;

namespace Ascendants {
    // Mantém contraste em controles indisponíveis, inclusive no renderizador do Mono.
    sealed class ActionButton : Button {
        protected override void OnPaint(PaintEventArgs e) {
            if(Enabled) {base.OnPaint(e);return;}
            e.Graphics.Clear(Color.FromArgb(13,30,47));
            using(var pen=new Pen(Color.FromArgb(44,65,85)))
                e.Graphics.DrawRectangle(pen,0,0,Width-1,Height-1);
            TextRenderer.DrawText(e.Graphics,Text,Font,ClientRectangle,Color.FromArgb(157,174,195),
                TextFormatFlags.HorizontalCenter|TextFormatFlags.VerticalCenter|TextFormatFlags.NoPrefix);
        }
    }
    public class Window : Form {
        static Color C(string s){return ColorTranslator.FromHtml("#"+s);}
        static readonly Color Sky=C("081424"),PanelColor=C("102338"),Line=C("375269"),
            Gold=C("FFDA87"),Bright=C("F3F6FF"),Aqua=C("76F1DF"),Muted=C("B6C7D9"),Bad=C("FFABA1");
        static Font FontPx(int size,bool bold=false) {
            return new Font(Environment.OSVersion.Platform==PlatformID.Win32NT?"Segoe UI":"DejaVu Sans",
                size,bold?FontStyle.Bold:FontStyle.Regular,GraphicsUnit.Pixel);
        }
        static Image Art(string id) {
            using(var s=typeof(Window).Assembly.GetManifestResourceStream(id))
            using(var b=Image.FromStream(s))return new Bitmap(b);
        }
        readonly Image hero=Art("arte"),logo=Art("marca"),emblem=Art("avatar"),arena=Art("arena");
        readonly Profile profile;
        readonly ISource http;
        Library library;
        Receipt installed;
        Release latest;
        bool offline,checkedNow,ready,busy,launching,failed,closing;
        string page="home",message="",error="",taskName="";
        Transfer progress;
        CancellationTokenSource cancel;
        TextBox input,body;
        Button home,news,files,account,play,update,repair,check,choose,commit,back,stop,more;
        Button gameDir,saveDir,logDir,restore;
        readonly string savePath=Profile.Saves;
        readonly string logPath=Path.Combine(Profile.Saves,"logs");

        public Window(Profile preferences, ISource source) {
            profile=preferences; http=source;
            library=new Library(profile.library,http,Library.Running);
            latest=Profile.Cached(Profile.News);
            Text="Arena of Ascendants   •   Launcher";
            AutoScaleMode=AutoScaleMode.None;
            ClientSize=new Size(1040,680);
            FormBorderStyle=FormBorderStyle.FixedSingle;
            MaximizeBox=false; StartPosition=FormStartPosition.CenterScreen;
            DoubleBuffered=true; BackColor=Sky; KeyPreview=true;
            if(Environment.OSVersion.Platform==PlatformID.Win32NT)
                Icon=Icon.ExtractAssociatedIcon(typeof(Window).Assembly.Location);
            home=Btn("Início",92,15,94,43,()=>Go("home"));
            news=Btn("Notícias",198,15,110,43,()=>Go("news"));
            files=Btn("Arquivos",320,15,116,43,()=>Go("files"));
            account=Btn("",783,15,231,43,()=>Go("profile"));
            play=Btn("Jogar",53,361,239,57,Play,21);
            update=Btn("Instalar",305,361,178,57,Install,16);
            check=Btn("Verificar versão",53,433,201,38,Check);
            repair=Btn("Reparar",266,433,217,38,Repair);
            stop=Btn("Cancelar",53,433,160,38,()=>{cancel.Cancel();stop.Enabled=false;});
            more=Btn("Ler notas",854,578,134,43,()=>Go("news"));
            body=new TextBox {ReadOnly=true,Multiline=true,ScrollBars=ScrollBars.Vertical,WordWrap=true,
                BorderStyle=BorderStyle.None,Font=FontPx(16),BackColor=PanelColor,ForeColor=Bright,
                Bounds=new Rectangle(76,265,535,245),AccessibleName="Notas da versão"};
            Controls.Add(body);
            input=new TextBox {Font=FontPx(22),BackColor=C("19324B"),ForeColor=Bright,BorderStyle=BorderStyle.FixedSingle,
                Bounds=new Rectangle(60,285,418,38),MaxLength=16,AccessibleName="Nome do jogador"};
            Controls.Add(input);
            input.KeyDown+=(s,e)=>{if(e.KeyCode==Keys.Enter){e.SuppressKeyPress=true;SaveName();}};
            commit=Btn("Salvar nome",60,402,219,52,SaveName,17);
            back=Btn("Voltar",60,572,159,42,()=>Go("home"));
            choose=Btn("Escolher pasta",60,282,217,45,Choose);
            gameDir=Btn("Abrir pasta do jogo",290,282,235,45,()=>Open(library.Folder(installed)));
            saveDir=Btn("Saves e configurações",60,391,217,45,()=>Open(savePath));
            logDir=Btn("Abrir logs",290,391,235,45,()=>Open(logPath));
            restore=Btn("Restaurar versão anterior",60,457,293,45,Restore);
            KeyDown+=(s,e)=>{if(e.KeyCode==Keys.Escape&&!busy)Go("home");};
            FormClosing+=(s,e)=>{
                if(busy){closing=true;cancel.Cancel();e.Cancel=true;}
            };
            RefreshState();
            Shown+=(s,e)=>Check();
        }
        Button Btn(string title,int x,int y,int w,int h,Action act,int size=14) {
            var b=new ActionButton {Text=title,Font=FontPx(size,true),FlatStyle=FlatStyle.Flat,
                ForeColor=Bright,BackColor=PanelColor,Bounds=new Rectangle(x,y,w,h),UseMnemonic=false,
                Cursor=Cursors.Hand,TabIndex=Controls.Count,UseVisualStyleBackColor=false};
            b.FlatAppearance.BorderColor=Line;
            b.GotFocus+=(s,e)=>{b.FlatAppearance.BorderSize=2;b.FlatAppearance.BorderColor=Aqua;};
            b.LostFocus+=(s,e)=>{b.FlatAppearance.BorderSize=1;b.FlatAppearance.BorderColor=Line;};
            b.Click+=(s,e)=>{try{act();}catch(Exception ex){Fail(ex);RefreshState();}};
            Controls.Add(b); return b;
        }
        void Primary(Button b,bool active) {
            b.BackColor=active?Gold:PanelColor; b.ForeColor=active?Sky:Bright;
            b.FlatAppearance.MouseOverBackColor=active?C("FFEAAC"):C("22455D");
        }
        void Go(string to) {
            if(busy)return;
            if(page=="profile" && to!="profile" && error.StartsWith("Nome inválido")){error="";failed=false;}
            page=to;
            if(to=="profile")input.Text=profile.name;
            RefreshState();
            if(to=="profile"){input.Focus();input.SelectAll();}
        }
        void SaveName() {
            if(busy)return;
            if(!Profile.Valid(input.Text)) {
                error="Nome inválido ou reservado. Escolha outro.";failed=true;Invalidate();return;
            }
            var prior=profile.name;
            profile.name=input.Text;
            try { profile.Save(Profile.Config); } catch {profile.name=prior;throw;}
            failed=false;error="";message="Perfil salvo neste computador.";Go("home");
        }
        void Choose() {
            using(var dlg=new FolderBrowserDialog{Description="Escolha a pasta que vai receber a biblioteca ArenaOfAscendants",ShowNewFolderButton=true}) {
                if(dlg.ShowDialog()!=DialogResult.OK)return;
                var dest=Path.Combine(dlg.SelectedPath,"ArenaOfAscendants");
                if(dest.StartsWith(@"\\") || dest.Length>145 || dest.StartsWith(savePath,StringComparison.OrdinalIgnoreCase))
                    throw new InvalidDataException("Escolha uma pasta local mais curta, fora dos saves.");
                var selected=new Library(dest,http,Library.Running);
                selected.Current();Directory.CreateDirectory(dest);
                string prior=profile.library;
                profile.library=dest;
                try {profile.Save(Profile.Config);}catch{profile.library=prior;throw;}
                library=selected;failed=false;message="Pasta escolhida. A anterior foi preservada.";
                RefreshState();
            }
        }
        void Open(string path) {
            if(Directory.Exists(path))Process.Start(new ProcessStartInfo(path){UseShellExecute=true});
        }
        bool Newer {get{return latest!=null && (installed==null || latest.Number()>installed.build);}}
        void RefreshState() {
            try {installed=library.Current();}
            catch(Exception ex){installed=null;Fail(ex);}
            bool main=page=="home",file=page=="files";ready=false;
            try {ready=library.Ready(installed);}catch(Exception ex){Fail(ex);}
            bool needs=Newer || !ready;
            account.Text=profile.name==""?"Entrar  •  perfil local":profile.name+"  /  Trocar";
            if(account.Font.Size!=(profile.name.Length>13?12:14))account.Font=FontPx(profile.name.Length>13?12:14,true);
            account.AccessibleName="Perfil local. "+account.Text;
            foreach(var b in new[]{home,news,files,account}) {
                b.Enabled=!busy;
                b.ForeColor=Muted;b.BackColor=Sky;
            }
            var active=main?home:page=="news"?news:file?files:account;
            active.ForeColor=Aqua;active.BackColor=PanelColor;
            back.Visible=!main&&!busy;
            commit.Visible=input.Visible=page=="profile";
            Primary(commit,true);
            body.Visible=page=="news";
            if(body.Visible)body.Text=latest==null?"Ainda não há notícias salvas. Conecte-se e clique em Verificar versão.":
                (String.IsNullOrWhiteSpace(latest.body)?"Sem notas para esta versão.":latest.body.Replace("\r","").Replace("\n",Environment.NewLine));
            choose.Visible=gameDir.Visible=saveDir.Visible=logDir.Visible=restore.Visible=file;
            gameDir.Enabled=ready;saveDir.Enabled=Directory.Exists(savePath);
            logDir.Enabled=Directory.Exists(logPath);restore.Enabled=library.HasBackup;
            play.Visible=update.Visible=check.Visible=repair.Visible=main&&!busy;
            play.Enabled=ready;update.Enabled=latest!=null && needs;
            update.Text=installed==null?"Instalar":Newer?"Atualizar":ready?"Atualizado":"Reinstalar";
            check.Text=failed||offline?"Tentar de novo":"Verificar versão";
            repair.Enabled=installed!=null;
            Primary(play,!needs);Primary(update,needs && latest!=null);
            stop.Visible=main&&busy;stop.Enabled=busy&&!launching;
            more.Visible=main;more.Enabled=!busy;
            Invalidate();
        }
        void Fail(Exception ex) {
            failed=true;
            offline=ex is WebException;
            error=ex is InvalidDataException || ex is InvalidOperationException || offline ? ex.Message :
                ex is UnauthorizedAccessException?"Sem acesso. Escolha uma pasta do seu usuário.":
                ex is IOException?"Falha de leitura ou gravação. Confira a rede, o espaço e as permissões.":
                "Não foi possível concluir. Verifique os arquivos e tente novamente.";
            message="";
        }
        async void Run(string action,Func<Action<Transfer>,CancellationToken,string> work,Action done=null) {
            if(busy)return;
            page="home";busy=true;failed=false;message=error="";
            cancel=new CancellationTokenSource();taskName=action;progress=new Transfer(action);
            RefreshState();
            var run=cancel;
            var reporter=new Progress<Transfer>(p=>{
                if(busy && run==cancel){progress=p;Invalidate();}
            });
            try {
                message=await Task.Run(()=>work(((IProgress<Transfer>)reporter).Report,cancel.Token));
                if(done!=null)done();
            } catch(Exception ex) {
                if(cancel.IsCancellationRequested)message="Cancelado. A instalação foi preservada.";
                else Fail(ex);
            } finally {
                busy=false;launching=false;cancel.Dispose();RefreshState();
                if(closing)Close();
            }
        }
        void Check() {
            Release result=null;
            Run("Verificando versão",(show,t)=>{
                result=GitHub.Fetch(http,t);
                Safe.Save(Profile.News,Json.Write(result));
                return "";
            },()=>{latest=result;checkedNow=true;offline=false;});
        }
        void Install() {
            if(latest!=null) Run("Preparando instalação",(show,t)=>library.Install(latest,show,t));
        }
        void Repair(){Run("Verificando arquivos",library.Repair);}
        void Restore(){
            if(MessageBox.Show("Voltar à instalação anterior?","Restaurar",MessageBoxButtons.YesNo)==DialogResult.Yes)
                Run("Restaurando",(show,t)=>{library.Rollback();return "Versão anterior restaurada.";});
        }
        void Play() {
            if(!Profile.Valid(profile.name)){Go("profile");return;}
            launching=true;
            Run("Preparando jogo",(show,t)=>{
                library.Idle();
                if(library.Damaged(installed,t).Length>0)throw new InvalidDataException("Arquivo em falta ou corrompido. Use Reparar.");
                var start=Profile.StartInfo(library,installed,profile.name,savePath);
                using(var process=Process.Start(start)){}
                return "Jogo iniciado.";
            });
        }
        void LabelAt(Graphics g,string text,int x,int y,int w,int h,int px,Color color,bool bold=false) {
            using(var f=FontPx(px,bold))
            using(var brush=new SolidBrush(color))
            using(var fmt=new StringFormat{Trimming=StringTrimming.EllipsisCharacter,FormatFlags=StringFormatFlags.LineLimit})
                g.DrawString(text??"",f,brush,new RectangleF(x,y,w,h),fmt);
        }
        static void Box(Graphics g,Color c,int x,int y,int w,int h) {
            using(var b=new SolidBrush(c))g.FillRectangle(b,x,y,w,h);
        }
        Bitmap backdrop;
        void DrawBackground() {
            backdrop=new Bitmap(1040,680);
            using(var g=Graphics.FromImage(backdrop)) {
                g.Clear(Sky);
                g.InterpolationMode=InterpolationMode.HighQualityBicubic;
                g.DrawImage(hero,501,53,540,720);
                using(var b=new LinearGradientBrush(new Rectangle(499,60,201,620),Sky,Color.FromArgb(0,Sky),0f))
                    g.FillRectangle(b,500,60,200,620);
                using(var b=new LinearGradientBrush(new Rectangle(0,446,1040,235),Color.FromArgb(0,Sky),Sky,90f))
                    g.FillRectangle(b,0,447,1040,233);
                var random=new Random(62);
                for(int i=0;i<370;i++) {
                    int x=random.Next(680),y=random.Next(70,660);
                    Box(g,Color.FromArgb(random.Next(35,145),i%3==0?Gold:Aqua),x,y,1,1);
                    if(i%24==0){Box(g,Color.FromArgb(135,Gold),x-2,y,5,1);Box(g,Color.FromArgb(130,Gold),x,y-2,1,5);}
                }
                Box(g,Sky,0,0,1040,72);Box(g,Line,0,71,1040,1);
                g.DrawImage(emblem,22,7,58,58);
            }
        }
        protected override void OnPaint(PaintEventArgs e) {
            var g=e.Graphics;
            if(backdrop==null)DrawBackground();
            g.DrawImageUnscaled(backdrop,0,0);
            g.InterpolationMode=InterpolationMode.HighQualityBicubic;
            g.SmoothingMode=SmoothingMode.AntiAlias;
            using(var brush=new SolidBrush(Gold))g.FillEllipse(brush,727,15,42,42);
            using(var font=FontPx(18,true))
            using(var brush=new SolidBrush(Sky))
            using(var format=new StringFormat{Alignment=StringAlignment.Center,LineAlignment=StringAlignment.Center})
                g.DrawString(profile.name==""?"?":profile.name.Substring(0,1).ToUpperInvariant(),font,brush,new RectangleF(727,14,42,42),format);
            if(page=="home")DrawHome(g);else DrawSection(g);
        }
        void DrawHome(Graphics g) {
            g.DrawImage(logo,73,96,380,156);
            string state=busy?taskName:failed?(offline?"Offline":"Erro"):installed==null?"Não instalado":
                Newer?"Atualização disponível":!ready?"Reparo necessário":offline?"Offline":checkedNow?"Atualizado":"Versão local";
            var color=failed?Bad:busy||Newer?Gold:Aqua;
            using(var brush=new SolidBrush(color))g.FillEllipse(brush,55,284,9,9);
            AccessibleDescription=state+" "+message+" "+error;
            LabelAt(g,state,72,275,426,30,18,color,true);
            string local=installed==null?"—":"#"+installed.build;
            string remote=latest==null?"—":"#"+latest.Number();
            LabelAt(g,"Instalada  "+local+"      /      Mais recente  "+remote+(offline?"  (cache)":""),52,311,461,31,15,Muted);
            if(busy) {
                var p=progress;
                LabelAt(g,p.Phase,52,355,443,31,16,Bright,true);
                Box(g,Line,54,392,428,8);
                if(p.Total>0)Box(g,Aqua,54,392,(int)(428.0*p.Done/p.Total),8);
                else Box(g,Gold,54,392,48,8);
                if(p.Rate>0 && p.Total>0)LabelAt(g,String.Format("{0:0}%   {1:0.0} / {2:0.0} MB   •   {3:0.0} MB/s",100.0*p.Done/p.Total,p.Done/1e6,p.Total/1e6,p.Rate/1e6),52,406,475,24,14,Aqua,true);
            }
            LabelAt(g,failed?error:message!=""?message:installed==null?"Para escolher onde instalar, abra Arquivos.":"Seu progresso fica salvo neste computador.",52,488,513,50,14,failed?Bad:Muted);
            Box(g,Line,31,544,978,114);Box(g,PanelColor,32,545,976,112);
            g.DrawImage(arena,33,546,189,110);
            Box(g,Gold,222,545,2,112);
            LabelAt(g,"NOTÍCIAS    /    "+(latest==null?"ARENA OF ASCENDANTS":"BUILD "+latest.Number()),247,558,560,20,12,Gold,true);
            LabelAt(g,latest==null?"Notícias da arena":latest.name,246,580,584,33,19,Bright,true);
            LabelAt(g,latest==null?"As notas ficarão disponíveis após a primeira conexão.":(latest.body??"").Replace('\n',' '),246,613,570,24,14,Muted);
        }
        void DrawSection(Graphics g) {
            Box(g,Color.FromArgb(110,Sky),0,72,1040,608);
            Box(g,PanelColor,38,107,605,541);Box(g,Gold,38,107,605,2);
            bool user=page=="profile",info=page=="news";
            LabelAt(g,"ARENA OF ASCENDANTS     /     "+(user?"IDENTIDADE":info?"ATUALIZAÇÕES":"BIBLIOTECA"),58,134,540,23,12,Gold,true);
            LabelAt(g,user?"Perfil local":info?"Notícias da arena":"Arquivos do jogo",57,165,570,55,30,Bright,true);
            if(user) {
                LabelAt(g,"Nome do jogador",59,248,442,32,17,Aqua,true);
                LabelAt(g,"De 3 a 16 letras, números, hífen ou sublinhado.",59,334,532,48,15,Muted);
                LabelAt(g,"O launcher guarda apenas o nome. A senha e o progresso são gerenciados pelo jogo. No build 62, a conta lembrada tem prioridade.",59,473,532,81,15,Muted);
            } else if(info) {
                LabelAt(g,latest==null?"Sem conexão":latest.name+(offline?"   •   cache":""),59,220,550,36,16,Aqua,true);
            } else {
                LabelAt(g,library.Root,59,218,554,61,15,Muted);
                LabelAt(g,"Dados locais do Godot",59,351,513,31,17,Aqua,true);
                LabelAt(g,"Trocar a pasta mantém a biblioteca anterior no disco.",59,517,542,51,14,Muted);
            }
            if(failed&&!info) LabelAt(g,error,293,user?401:567,325,64,14,Bad,true);
        }
        protected override void Dispose(bool disposing) {
            if(disposing) {
                if(backdrop!=null)backdrop.Dispose();
                hero.Dispose();logo.Dispose();emblem.Dispose();arena.Dispose();
            }
            base.Dispose(disposing);
        }
    }
}
