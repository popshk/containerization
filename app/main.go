package main

import (
	"fmt"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"strings"
)

func main() {
	if len(os.Args) < 2 {
		usage()
		os.Exit(2)
	}

	switch os.Args[1] {
	case "serve":
		if err := serve(); err != nil {
			fmt.Fprintln(os.Stderr, err)
			os.Exit(1)
		}
	case "write":
		if len(os.Args) < 3 {
			usage()
			os.Exit(2)
		}
		if err := writeNote(strings.Join(os.Args[2:], " ")); err != nil {
			fmt.Fprintln(os.Stderr, err)
			os.Exit(1)
		}
	case "read":
		if err := readNotes(); err != nil {
			fmt.Fprintln(os.Stderr, err)
			os.Exit(1)
		}
	case "fetch":
		if len(os.Args) != 3 {
			usage()
			os.Exit(2)
		}
		if err := fetch(os.Args[2]); err != nil {
			fmt.Fprintln(os.Stderr, err)
			os.Exit(1)
		}
	default:
		usage()
		os.Exit(2)
	}
}

func usage() {
	fmt.Fprintln(os.Stderr, "usage: notes serve | write <text> | read | fetch <url>")
}

func notesPath() string {
	dir := os.Getenv("DATA_DIR")
	if dir == "" {
		dir = "/data"
	}
	return filepath.Join(dir, "notes.txt")
}

func writeNote(text string) error {
	path := notesPath()
	if err := os.MkdirAll(filepath.Dir(path), 0o755); err != nil {
		return err
	}
	f, err := os.OpenFile(path, os.O_APPEND|os.O_CREATE|os.O_WRONLY, 0o644)
	if err != nil {
		return err
	}
	defer f.Close()
	if _, err := fmt.Fprintln(f, text); err != nil {
		return err
	}
	fmt.Printf("wrote %s\n", path)
	return nil
}

func readNotes() error {
	b, err := os.ReadFile(notesPath())
	if os.IsNotExist(err) {
		fmt.Println("(empty)")
		return nil
	}
	if err != nil {
		return err
	}
	fmt.Print(string(b))
	return nil
}

func serve() error {
	addr := os.Getenv("ADDR")
	if addr == "" {
		addr = ":8080"
	}
	host, _ := os.Hostname()

	mux := http.NewServeMux()
	mux.HandleFunc("/health", func(w http.ResponseWriter, r *http.Request) {
		if r.Method != http.MethodGet {
			http.Error(w, "method not allowed", http.StatusMethodNotAllowed)
			return
		}
		fmt.Fprintf(w, "ok %s\n", host)
	})
	mux.HandleFunc("/notes", func(w http.ResponseWriter, r *http.Request) {
		switch r.Method {
		case http.MethodGet:
			b, err := os.ReadFile(notesPath())
			if os.IsNotExist(err) {
				return
			}
			if err != nil {
				http.Error(w, err.Error(), http.StatusInternalServerError)
				return
			}
			_, _ = w.Write(b)
		case http.MethodPost:
			body, err := io.ReadAll(io.LimitReader(r.Body, 1<<20))
			if err != nil {
				http.Error(w, err.Error(), http.StatusBadRequest)
				return
			}
			text := strings.TrimSpace(string(body))
			if text == "" {
				http.Error(w, "empty body", http.StatusBadRequest)
				return
			}
			if err := writeNote(text); err != nil {
				http.Error(w, err.Error(), http.StatusInternalServerError)
				return
			}
			fmt.Fprintln(w, "stored")
		default:
			http.Error(w, "method not allowed", http.StatusMethodNotAllowed)
		}
	})

	fmt.Printf("listening on %s as %s\n", addr, host)
	return http.ListenAndServe(addr, mux)
}

func fetch(url string) error {
	resp, err := http.Get(url)
	if err != nil {
		return err
	}
	defer resp.Body.Close()
	body, err := io.ReadAll(io.LimitReader(resp.Body, 1<<20))
	if err != nil {
		return err
	}
	fmt.Printf("HTTP %d\n%s", resp.StatusCode, body)
	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		return fmt.Errorf("remote status %d", resp.StatusCode)
	}
	return nil
}
