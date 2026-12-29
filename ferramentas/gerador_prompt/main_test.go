package main

import (
	"os"
	"path/filepath"
	"testing"
)

func TestGravarEscreveATela(t *testing.T) {
	pagina, err := gravar(filepath.Join(t.TempDir(), "pasta nova"))
	if err != nil {
		t.Fatal(err)
	}
	for _, nome := range []string{"index.html", "dados.js", "prompt.js"} {
		if info, err := os.Stat(filepath.Join(filepath.Dir(pagina), nome)); err != nil || info.Size() == 0 {
			t.Fatalf("%s não foi gravado: %v", nome, err)
		}
	}
}

func TestEnderecoDoWindowsComEspacoEAcento(t *testing.T) {
	got := enderecoArquivo(`C:\Users\João Silva\x\index.html`)
	want := "file:///C:/Users/Jo%C3%A3o%20Silva/x/index.html"
	if got != want {
		t.Fatalf("got %s, want %s", got, want)
	}
}
