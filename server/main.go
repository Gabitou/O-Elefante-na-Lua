package main

import (
	"fmt"
	"net"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
)

func main() {
	// Find a free port
	listener, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		fmt.Fprintf(os.Stderr, "Erro ao alocar porta: %v\n", err)
		os.Exit(1)
	}

	port := listener.Addr().(*net.TCPAddr).Port
	listener.Close()

	// Resolve public directory (relative to executable)
	exePath, err := os.Executable()
	if err != nil {
		exePath = "."
	}
	exeDir := filepath.Dir(exePath)

	// Try to find public dir relative to executable, then relative to cwd
	publicDir := filepath.Join(exeDir, "public")
	if _, err := os.Stat(publicDir); os.IsNotExist(err) {
		publicDir = filepath.Join(exeDir, "..", "public")
	}
	if _, err := os.Stat(publicDir); os.IsNotExist(err) {
		// Try current working directory
		cwd, _ := os.Getwd()
		publicDir = filepath.Join(cwd, "public")
	}
	if _, err := os.Stat(publicDir); os.IsNotExist(err) {
		fmt.Fprintf(os.Stderr, "Diretório 'public' não encontrado!\n")
		os.Exit(1)
	}

	// Also serve src/ directory for Lua files
	srcDir := filepath.Join(filepath.Dir(publicDir), "src")

	addr := fmt.Sprintf("127.0.0.1:%d", port)
	url := fmt.Sprintf("http://%s", addr)

	// Setup file server with multiple directories
	mux := http.NewServeMux()

	// Serve public files at root
	mux.Handle("/", http.FileServer(http.Dir(publicDir)))

	// Serve src/ directory at /src/
	if _, err := os.Stat(srcDir); err == nil {
		mux.Handle("/src/", http.StripPrefix("/src/", http.FileServer(http.Dir(srcDir))))
	}

	// Serve assets/ directory at /assets/
	assetsDir := filepath.Join(filepath.Dir(publicDir), "assets")
	if _, err := os.Stat(assetsDir); err == nil {
		mux.Handle("/assets/", http.StripPrefix("/assets/", http.FileServer(http.Dir(assetsDir))))
	}

	// Serve locales/ directory at /locales/
	localesDir := filepath.Join(filepath.Dir(publicDir), "locales")
	if _, err := os.Stat(localesDir); err == nil {
		mux.Handle("/locales/", http.StripPrefix("/locales/", http.FileServer(http.Dir(localesDir))))
	}

	fmt.Printf("🐘 O Elefante na Lua\n")
	fmt.Printf("   Servidor: %s\n", url)
	fmt.Printf("   Public:   %s\n", publicDir)
	fmt.Printf("   Pressione Ctrl+C para encerrar.\n\n")

	// Open browser
	go openBrowser(url)

	// Start server (localhost only for security)
	server := &http.Server{
		Addr:    addr,
		Handler: mux,
	}

	if err := server.ListenAndServe(); err != nil {
		fmt.Fprintf(os.Stderr, "Erro no servidor: %v\n", err)
		os.Exit(1)
	}
}

func openBrowser(url string) {
	var cmd *exec.Cmd

	switch runtime.GOOS {
	case "windows":
		cmd = exec.Command("rundll32", "url.dll,FileProtocolHandler", url)
	case "darwin":
		cmd = exec.Command("open", url)
	default: // linux, freebsd, etc.
		cmd = exec.Command("xdg-open", url)
	}

	if err := cmd.Start(); err != nil {
		fmt.Fprintf(os.Stderr, "Não foi possível abrir o navegador: %v\n", err)
		fmt.Printf("Abra manualmente: %s\n", url)
	}
}
