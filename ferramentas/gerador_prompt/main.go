// Gerador de prompt: grava a tela numa pasta do usuário e abre numa janela do Edge, sem internet.
package main

import (
	"embed"
	"io/fs"
	"net/url"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
)

//go:embed app
var arquivos embed.FS

// gravar copia a tela embutida para destino e devolve o caminho do index.html.
func gravar(destino string) (string, error) {
	if err := os.MkdirAll(destino, 0o755); err != nil {
		return "", err
	}
	lista, err := fs.ReadDir(arquivos, "app")
	if err != nil {
		return "", err
	}
	for _, a := range lista {
		dados, err := arquivos.ReadFile("app/" + a.Name())
		if err != nil {
			return "", err
		}
		if err := os.WriteFile(filepath.Join(destino, a.Name()), dados, 0o644); err != nil {
			return "", err
		}
	}
	return filepath.Join(destino, "index.html"), nil
}

// enderecoArquivo transforma um caminho (com espaços ou acentos) em URL file://.
func enderecoArquivo(caminho string) string {
	p := strings.ReplaceAll(caminho, `\`, "/")
	if !strings.HasPrefix(p, "/") {
		p = "/" + p
	}
	return (&url.URL{Scheme: "file", Path: p}).String()
}

func abrir(pagina string) error {
	for _, base := range []string{os.Getenv("ProgramFiles(x86)"), os.Getenv("ProgramFiles"), os.Getenv("LocalAppData")} {
		edge := filepath.Join(base, "Microsoft", "Edge", "Application", "msedge.exe")
		if _, err := os.Stat(edge); base != "" && err == nil {
			return exec.Command(edge, "--app="+enderecoArquivo(pagina), "--window-size=1200,860").Start()
		}
	}
	// sem Edge: abre no navegador padrão
	return exec.Command("rundll32", "url.dll,FileProtocolHandler", pagina).Start()
}

func main() {
	base, err := os.UserCacheDir() // no Windows: %LocalAppData%
	if err != nil {
		base = os.TempDir()
	}
	pagina, err := gravar(filepath.Join(base, "ArenaGeradorPrompt"))
	if err == nil {
		err = abrir(pagina)
	}
	if err != nil {
		avisar("Não consegui abrir o gerador: " + err.Error())
		os.Exit(1)
	}
}
