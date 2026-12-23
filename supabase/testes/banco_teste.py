"""Banco descartável para testar o servidor da conta sem tocar no Supabase de verdade.

Sobe um Postgres novo numa pasta temporária e, na frente dele, o PostgREST (o mesmo programa que o
Supabase usa para a API /rest/v1). Imita os papéis e as permissões padrão do Supabase, que dão tudo
a anon e authenticated em tabela e função nova: assim o teste acusa se a migração esquecer de fechar.

Precisa de: Postgres 15 ou mais novo, e o PostgREST no PATH ou em POSTGREST_BIN.
Se a extensão supabase_vault estiver instalada, usa a de verdade; senão usa um cofre de mentira
com a mesma interface (create_secret e decrypted_secrets).
"""
import base64, glob, hashlib, hmac, json, os, pathlib, secrets, shutil, socket, subprocess, tempfile, time
import urllib.error, urllib.request

RAIZ = pathlib.Path(__file__).resolve().parents[2]

PAPEIS = """
create role anon nologin; create role authenticated nologin; create role service_role nologin bypassrls;
create role authenticator login noinherit; grant anon, authenticated, service_role to authenticator;
create schema extensions; create schema auth; create schema vault;
create table auth.users (id uuid primary key);
create function auth.uid() returns uuid language sql stable as
  $$ select nullif(current_setting('request.jwt.claims', true)::json->>'sub', '')::uuid $$;
grant usage on schema public, auth, extensions to anon, authenticated, service_role;
grant execute on function auth.uid() to anon, authenticated, service_role;
alter default privileges in schema public grant all on tables to anon, authenticated, service_role;
alter default privileges in schema public grant all on functions to anon, authenticated, service_role;
alter default privileges in schema public grant all on sequences to anon, authenticated, service_role;
create extension pgcrypto with schema extensions;
"""
COFRE_FALSO = """
create table vault.secrets (id uuid primary key default gen_random_uuid(), name text unique, secret text);
create view vault.decrypted_secrets as select id, name, secret as decrypted_secret from vault.secrets;
create function vault.create_secret(new_secret text, new_name text default null, new_description text default '')
  returns uuid language sql as $$ insert into vault.secrets (name, secret) values (new_name, new_secret) returning id $$;
"""


def _porta():
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


def _pasta_postgres():
    achados = sorted(glob.glob("/usr/lib/postgresql/*/bin"), key=lambda p: int(p.split("/")[4]))
    if achados:
        return achados[-1]
    return str(pathlib.Path(shutil.which("initdb")).parent)


class Banco:
    def __init__(self):
        self.dir = tempfile.mkdtemp(prefix="arena-banco-")
        self.bin = _pasta_postgres()
        self.como = []
        if os.geteuid() == 0:            # o Postgres não roda como root
            shutil.chown(self.dir, "postgres")
            self.como = ["runuser", "-u", "postgres", "--"]
        self.porta, self.porta_api = _porta(), _porta()
        self.segredo = secrets.token_hex(32)      # assina os logins de mentira
        self.url = "http://127.0.0.1:%d" % self.porta_api
        self.api = None
        dados = self.dir + "/dados"
        self._rodar([self.bin + "/initdb", "-D", dados, "-U", "postgres", "-A", "trust", "-E", "UTF8", "--locale=C.UTF-8"])
        extras = "-k %s -p %d -c listen_addresses=127.0.0.1 -c fsync=off" % (self.dir, self.porta)
        self.cofre_real = bool(glob.glob("/usr/share/postgresql/*/extension/supabase_vault.control"))
        if self.cofre_real:
            chave = self.dir + "/chave.sh"
            pathlib.Path(chave).write_text("#!/bin/sh\necho %s\n" % secrets.token_hex(32))
            os.chmod(chave, 0o755)
            extras += " -c shared_preload_libraries=supabase_vault -c vault.getkey_script=" + chave
        self._rodar([self.bin + "/pg_ctl", "-D", dados, "-w", "-l", self.dir + "/pg.log", "-o", extras, "start"])
        self.sql(PAPEIS)
        self.sql("create extension supabase_vault with schema vault" if self.cofre_real else COFRE_FALSO)

    def _rodar(self, cmd):
        r = subprocess.run(self.como + cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, cwd="/") \
            if "start" not in cmd else subprocess.run(self.como + cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, cwd="/")
        if r.returncode:
            raise RuntimeError("%s falhou: %s" % (cmd[0], r.stdout))

    def sql(self, texto):
        """Roda como dono do banco (o SQL Editor do Supabase). Devolve o texto da última consulta."""
        r = subprocess.run([self.bin + "/psql", "-h", "127.0.0.1", "-p", str(self.porta), "-U", "postgres", "-qAtX",
                            "-v", "ON_ERROR_STOP=1", "-d", "postgres"], input=texto, capture_output=True, text=True)
        if r.returncode:
            raise RuntimeError(r.stderr.strip())
        return r.stdout.strip()

    def arquivo(self, nome):
        texto = (RAIZ / "supabase" / nome).read_text(encoding="utf-8")
        if not self.cofre_real:
            texto = texto.replace("create extension if not exists supabase_vault with schema vault;", "")
        self.sql(texto)

    def conjuntos_teste(self):
        """Põe à venda os conjuntos de conjuntos_teste.json (só neste banco descartável)."""
        self.sql("delete from public.gold_conjuntos")
        for i, c in enumerate(json.loads((RAIZ / "supabase/testes/conjuntos_teste.json").read_text(encoding="utf-8"))["conjuntos"]):
            self.sql("insert into public.gold_conjuntos (id, ordem, preco, recompensa) values ('%s', %d, %d, '%s')" % (
                c["id"], i, c["preco"], json.dumps(c["recompensa"])))

    def ligar_api(self):
        prog = os.environ.get("POSTGREST_BIN") or shutil.which("postgrest")
        if not prog:
            raise RuntimeError("PostgREST não achado: baixe em github.com/PostgREST/postgrest/releases e ponha em POSTGREST_BIN")
        env = dict(os.environ, PGRST_DB_URI="postgres://authenticator@127.0.0.1:%d/postgres" % self.porta,
                   PGRST_DB_SCHEMAS="public", PGRST_DB_ANON_ROLE="anon", PGRST_JWT_SECRET=self.segredo,
                   PGRST_SERVER_HOST="127.0.0.1", PGRST_SERVER_PORT=str(self.porta_api), PGRST_DB_POOL="20",
                   PGRST_LOG_LEVEL="crit")
        self.api = subprocess.Popen([prog], env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        for _ in range(100):
            try:
                urllib.request.urlopen(self.url + "/", timeout=1)
                return
            except OSError:      # inclui o 503 de quando ele ainda está lendo o banco
                time.sleep(0.1)
        raise RuntimeError("PostgREST não subiu")

    def token(self, papel, conta=None, validade=3600):
        def b64(b):
            return base64.urlsafe_b64encode(b).rstrip(b"=")
        corpo = {"role": papel, "exp": int(time.time()) + validade}
        if conta:
            corpo["sub"] = conta
        x = b64(b'{"alg":"HS256","typ":"JWT"}') + b"." + b64(json.dumps(corpo).encode())
        return (x + b"." + b64(hmac.new(self.segredo.encode(), x, hashlib.sha256).digest())).decode()

    def http(self, metodo, caminho, corpo=None, token=None, ip="203.0.113.1"):
        cab = {"Content-Type": "application/json", "cf-connecting-ip": ip, "Prefer": "return=representation"}
        if token:
            cab["Authorization"] = "Bearer " + token
        req = urllib.request.Request(self.url + caminho, method=metodo, headers=cab,
                                     data=None if corpo is None else json.dumps(corpo).encode())
        try:
            with urllib.request.urlopen(req, timeout=20) as r:
                cru = r.read().decode()
                return r.status, json.loads(cru) if cru else None
        except urllib.error.HTTPError as e:
            return e.code, json.loads(e.read().decode() or "null")

    def fechar(self):
        if self.api:
            self.api.terminate()
            self.api.wait()
        self._rodar([self.bin + "/pg_ctl", "-D", self.dir + "/dados", "-m", "immediate", "-w", "stop"])
        shutil.rmtree(self.dir, ignore_errors=True)
