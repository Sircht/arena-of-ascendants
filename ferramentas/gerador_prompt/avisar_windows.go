package main

import (
	"syscall"
	"unsafe"
)

func avisar(texto string) {
	t, _ := syscall.UTF16PtrFromString(texto)
	titulo, _ := syscall.UTF16PtrFromString("Gerador de Prompt")
	syscall.NewLazyDLL("user32.dll").NewProc("MessageBoxW").Call(0, uintptr(unsafe.Pointer(t)), uintptr(unsafe.Pointer(titulo)), 0x10)
}
