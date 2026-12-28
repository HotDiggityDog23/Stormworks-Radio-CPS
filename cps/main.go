// DMR CPS: codeplug editor for Stormworks DMR radios and sites.
package main

import (
	"bytes"
	"crypto/rand"
	"embed"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io"
	"io/fs"
	"net"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"runtime"
	"sort"
	"strings"
	"sync"
	"sync/atomic"
	"time"
)

//go:embed web
var web embed.FS

// bumped on every release, so a newer copy never hands over to an older one
const version = "13"

// the Roadworks Wireless Information System. Nothing is sent or fetched until somebody joins
const defaultList = "https://dmr.dispatch-sim.duckdns.org"

var docName = regexp.MustCompile(`^[A-Za-z0-9][A-Za-z0-9 \-()]{0,70}$`)
var nameOK = regexp.MustCompile(`^[A-Za-z0-9][A-Za-z0-9 \-]{0,60}$`)

func docOK(n string) bool { return docName.MatchString(n) }

func roaming() string {
	if d := os.Getenv("APPDATA"); d != "" {
		return d
	}
	d, _ := os.UserConfigDir()
	return d
}

func writeAtomic(p string, b []byte) error {
	t := p + ".tmp"
	if err := os.WriteFile(t, b, 0o644); err != nil {
		return err
	}
	return os.Rename(t, p)
}

func ours(p string) bool {
	f, err := os.Open(p)
	if err != nil {
		return false
	}
	defer f.Close()
	b := make([]byte, 1024)
	n, _ := io.ReadFull(f, b)
	return strings.Contains(string(b[:n]), `description="DMR CPS `)
}

func main() {
	micro := filepath.Join(roaming(), "Stormworks", "data", "microprocessors")
	data := filepath.Join(roaming(), "DMR CPS")
	state := filepath.Join(data, "system.json")
	os.MkdirAll(filepath.Join(data, "backups"), 0o755)
	docs := filepath.Join(data, "codeplugs")
	if h, err := os.UserHomeDir(); err == nil {
		if st, err := os.Stat(filepath.Join(h, "Documents")); err == nil && st.IsDir() {
			docs = filepath.Join(h, "Documents", "DMR CPS")
		}
	}
	os.MkdirAll(docs, 0o755)
	const ext = ".dmrcps"
	rb := make([]byte, 16)
	rand.Read(rb)
	token := hex.EncodeToString(rb)
	dirOK := func() bool { s, err := os.Stat(micro); return err == nil && s.IsDir() }

	mux := http.NewServeMux()
	sub, _ := fs.Sub(web, "web")
	mux.Handle("/", http.FileServer(http.FS(sub)))
	send := func(w http.ResponseWriter, v any) {
		w.Header().Set("Content-Type", "application/json")
		json.NewEncoder(w).Encode(v)
	}
	api := func(p string, f http.HandlerFunc) {
		mux.HandleFunc("/api/"+p, func(w http.ResponseWriter, r *http.Request) {
			if r.Header.Get("X-Token") != token && r.URL.Query().Get("t") != token {
				http.Error(w, "forbidden", 403)
				return
			}
			w.Header().Set("Cache-Control", "no-store")
			f(w, r)
		})
	}
	api("info", func(w http.ResponseWriter, r *http.Request) {
		send(w, map[string]any{"dir": micro, "ok": dirOK(), "docs": docs, "ver": version})
	})
	// the single-system file from the first version, so it can be split up once
	api("old", func(w http.ResponseWriter, r *http.Request) {
		b, err := os.ReadFile(state)
		if err != nil || !json.Valid(b) {
			send(w, nil)
			return
		}
		w.Write(b)
	})
	api("docs", func(w http.ResponseWriter, r *http.Request) {
		type D struct {
			File string          `json:"file"`
			Time int64           `json:"time"`
			Data json.RawMessage `json:"data"`
		}
		out := []D{}
		es, err := os.ReadDir(docs)
		if err != nil {
			http.Error(w, err.Error(), 500)
			return
		}
		for _, e := range es {
			if e.IsDir() || !strings.HasSuffix(e.Name(), ext) {
				continue
			}
			b, err := os.ReadFile(filepath.Join(docs, e.Name()))
			if err != nil || !json.Valid(b) {
				continue
			}
			t := int64(0)
			if i, err := e.Info(); err == nil {
				t = i.ModTime().UnixMilli()
			}
			out = append(out, D{strings.TrimSuffix(e.Name(), ext), t, b})
		}
		send(w, out)
	})
	api("doc", func(w http.ResponseWriter, r *http.Request) {
		var q struct {
			File, Old string
			Data      json.RawMessage
		}
		if r.Method != "POST" || json.NewDecoder(io.LimitReader(r.Body, 5<<20)).Decode(&q) != nil || !docOK(q.File) || (q.Old != "" && !docOK(q.Old)) || len(q.Data) == 0 {
			http.Error(w, "bad request", 400)
			return
		}
		p := filepath.Join(docs, q.File+ext)
		if !strings.EqualFold(q.File, q.Old) {
			if _, err := os.Stat(p); err == nil {
				http.Error(w, "exists", 409)
				return
			}
		}
		if err := writeAtomic(p, q.Data); err != nil {
			http.Error(w, err.Error(), 500)
			return
		}
		if q.Old != "" && !strings.EqualFold(q.File, q.Old) {
			os.Remove(filepath.Join(docs, q.Old+ext))
		}
		send(w, true)
	})
	api("deldoc", func(w http.ResponseWriter, r *http.Request) {
		var q struct{ File string }
		if r.Method != "POST" || json.NewDecoder(io.LimitReader(r.Body, 1<<16)).Decode(&q) != nil || !docOK(q.File) {
			http.Error(w, "bad request", 400)
			return
		}
		p := filepath.Join(docs, q.File+ext)
		b, err := os.ReadFile(p)
		if err == nil {
			err = os.WriteFile(filepath.Join(data, "backups", q.File+" "+time.Now().Format("2006-01-02 150405")+ext), b, 0o644)
		}
		if err == nil {
			err = os.Remove(p)
		}
		if err != nil {
			http.Error(w, err.Error(), 500)
			return
		}
		send(w, true)
	})
	// the shared channel list: next to the program, or in the codeplug folder if that can't be written
	const sysName = "DMR System.json"
	sysAt := []string{filepath.Join(docs, sysName)}
	if e, err := os.Executable(); err == nil {
		sysAt = append([]string{filepath.Join(filepath.Dir(e), sysName)}, sysAt...)
	}
	api("system", func(w http.ResponseWriter, r *http.Request) {
		if r.Method == "POST" {
			b, err := io.ReadAll(io.LimitReader(r.Body, 1<<20))
			if err != nil || !json.Valid(b) {
				http.Error(w, "bad request", 400)
				return
			}
			var nice bytes.Buffer
			json.Indent(&nice, b, "", " ")
			for _, p := range sysAt {
				if err = writeAtomic(p, nice.Bytes()); err == nil {
					send(w, map[string]any{"path": p})
					return
				}
			}
			http.Error(w, err.Error(), 500)
			return
		}
		for _, p := range sysAt {
			if i, err := os.Stat(p); err != nil || i.Size() > 1<<20 {
				continue
			}
			b, err := os.ReadFile(p)
			if err != nil {
				continue
			}
			// Notepad and some editors put a byte order mark in front
			b = []byte(strings.TrimPrefix(string(b), "\ufeff"))
			if !json.Valid(b) {
				send(w, map[string]any{"path": p, "bad": true})
				return
			}
			send(w, map[string]any{"path": p, "data": json.RawMessage(b)})
			return
		}
		send(w, nil)
	})
	// whether this person joined, the owner code if they have one, and a random number that marks radios as theirs
	type Link struct {
		Joined       bool
		Code, Client string
	}
	linkAt := filepath.Join(data, "link.json")
	var link Link
	if b, err := os.ReadFile(linkAt); err == nil {
		json.Unmarshal(b, &link)
	}
	var linkMu sync.Mutex
	def := defaultList
	if v, ok := os.LookupEnv("DMR_LIST"); ok {
		def = v
	}
	client := &http.Client{Timeout: 7 * time.Second, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}
	api("link", func(w http.ResponseWriter, r *http.Request) {
		linkMu.Lock()
		defer linkMu.Unlock()
		if r.Method == "POST" {
			var q struct {
				Joined bool
				Code   *string
			}
			if json.NewDecoder(io.LimitReader(r.Body, 1<<16)).Decode(&q) != nil {
				http.Error(w, "bad request", 400)
				return
			}
			link.Joined = q.Joined
			if q.Code != nil {
				link.Code = strings.TrimSpace(*q.Code)
			}
			if link.Client == "" {
				c := make([]byte, 16)
				rand.Read(c)
				link.Client = hex.EncodeToString(c)
			}
			b, _ := json.Marshal(link)
			if err := os.WriteFile(linkAt, b, 0o600); err != nil {
				http.Error(w, err.Error(), 500)
				return
			}
		}
		send(w, map[string]any{"url": def, "on": def != "" && link.Joined, "code": link.Code != ""})
	})
	api("shared", func(w http.ResponseWriter, r *http.Request) {
		linkMu.Lock()
		l := link
		linkMu.Unlock()
		do := r.URL.Query().Get("do")
		if def == "" || !l.Joined || !regexp.MustCompile(`^[a-z]{1,12}$`).MatchString(do) {
			http.Error(w, "not joined", 400)
			return
		}
		q, err := http.NewRequest(r.Method, def+"/"+do, io.LimitReader(r.Body, 1<<18))
		if err != nil {
			http.Error(w, "bad address", 400)
			return
		}
		q.Header.Set("Content-Type", "application/json")
		q.Header.Set("X-Code", l.Code)
		q.Header.Set("X-Client", l.Client)
		res, err := client.Do(q)
		if err != nil {
			http.Error(w, "Can't reach the system's server.", 502)
			return
		}
		defer res.Body.Close()
		b, err := io.ReadAll(io.LimitReader(res.Body, 1<<20))
		if err != nil || !json.Valid(b) {
			http.Error(w, "The system's server gave an answer this program doesn't understand.", 502)
			return
		}
		if res.StatusCode != 200 {
			var e struct{ Error string }
			json.Unmarshal(b, &e)
			if e.Error == "" {
				e.Error = "The system's server gave an answer this program doesn't understand."
			}
			http.Error(w, e.Error, res.StatusCode)
			return
		}
		w.Header().Set("Content-Type", "application/json")
		w.Write(b)
	})
	api("folder", func(w http.ResponseWriter, r *http.Request) {
		if r.Method == "POST" && runtime.GOOS == "windows" {
			exec.Command("explorer", docs).Start()
		}
		send(w, true)
	})
	api("files", func(w http.ResponseWriter, r *http.Request) {
		type F struct {
			Name string `json:"name"`
			Time int64  `json:"time"`
		}
		out := []F{}
		es, err := os.ReadDir(micro)
		if err != nil {
			http.Error(w, err.Error(), 500)
			return
		}
		for _, e := range es {
			if strings.HasSuffix(e.Name(), ".xml") && ours(filepath.Join(micro, e.Name())) {
				if i, err := e.Info(); err == nil {
					out = append(out, F{strings.TrimSuffix(e.Name(), ".xml"), i.ModTime().UnixMilli()})
				}
			}
		}
		sort.Slice(out, func(a, b int) bool { return out[a].Name < out[b].Name })
		send(w, out)
	})
	api("file", func(w http.ResponseWriter, r *http.Request) {
		n := r.URL.Query().Get("name")
		if n == "" || filepath.Base(n) != n || strings.ContainsAny(n, `/\:`) {
			http.Error(w, "bad name", 400)
			return
		}
		b, err := os.ReadFile(filepath.Join(micro, n+".xml"))
		if err != nil {
			http.Error(w, err.Error(), 404)
			return
		}
		send(w, string(b))
	})
	api("write", func(w http.ResponseWriter, r *http.Request) {
		var q struct {
			Name, Xml string
			Force     bool
		}
		if r.Method != "POST" || json.NewDecoder(io.LimitReader(r.Body, 5<<20)).Decode(&q) != nil || !nameOK.MatchString(q.Name) || !strings.Contains(q.Xml, "<microprocessor ") {
			http.Error(w, "bad request", 400)
			return
		}
		if !dirOK() {
			http.Error(w, "Can't find "+micro, 500)
			return
		}
		p := filepath.Join(micro, q.Name+".xml")
		if old, err := os.ReadFile(p); err == nil {
			if !q.Force && !ours(p) {
				http.Error(w, "exists", 409)
				return
			}
			if err := os.WriteFile(filepath.Join(data, "backups", q.Name+" "+time.Now().Format("2006-01-02 150405")+".xml"), old, 0o644); err != nil {
				http.Error(w, "Backup failed, nothing written: "+err.Error(), 500)
				return
			}
		}
		if err := writeAtomic(p, []byte(q.Xml)); err != nil {
			http.Error(w, err.Error(), 500)
			return
		}
		send(w, true)
	})

	// already open? show that one instead of starting a second copy
	run := filepath.Join(data, "running.txt")
	profile := filepath.Join(data, "window"+version)
	if b, err := os.ReadFile(run); err == nil {
		if u := string(b); strings.HasPrefix(u, "http://127.0.0.1:") {
			c := http.Client{Timeout: 700 * time.Millisecond}
			at := func(p string) string { return strings.Replace(u, "/?t=", "/api/"+p+"?t=", 1) }
			if res, err := c.Get(at("info")); err == nil {
				var v struct{ Ver string }
				json.NewDecoder(res.Body).Decode(&v)
				res.Body.Close()
				if res.StatusCode == 200 && v.Ver == version {
					if p := browser(); p != "" && runtime.GOOS == "windows" {
						exec.Command(p, args(u, profile)...).Start()
					}
					return
				}
				// a different version is still running: ask it to close, then carry on as our own copy
				if res, err := c.Get(at("quit")); err == nil {
					res.Body.Close()
				}
			}
		}
	}
	api("quit", func(w http.ResponseWriter, r *http.Request) {
		send(w, true)
		os.Remove(run)
		go func() { time.Sleep(300 * time.Millisecond); os.Exit(0) }()
	})
	api("bye", func(w http.ResponseWriter, r *http.Request) { idle.Store(limit - 1) })
	api("ping", func(w http.ResponseWriter, r *http.Request) { idle.Store(0) })

	ln, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		fmt.Println(err)
		os.Exit(1)
	}
	host := ln.Addr().String()
	url := "http://" + host + "/?t=" + token
	os.WriteFile(run, []byte(url), 0o600)
	defer func() {
		if b, _ := os.ReadFile(run); string(b) == url {
			os.Remove(run)
		}
	}()
	go http.Serve(ln, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Host != host {
			http.Error(w, "forbidden", 403)
			return
		}
		mux.ServeHTTP(w, r)
	}))
	if runtime.GOOS != "windows" {
		fmt.Println(url)
		wait(nil)
		return
	}
	window(url, profile)
}

// idle counts 5 second steps since the page last checked in (it does so every 30 seconds)
var idle atomic.Int64

const limit = 36

// wait returns once the window is closed, or the page has been gone for a while
func wait(closed <-chan struct{}) {
	for idle.Load() < limit {
		select {
		case <-closed:
			return
		case <-time.After(5 * time.Second):
			idle.Add(1)
		}
	}
}

func browser() string {
	for _, exe := range []string{`Microsoft\Edge\Application\msedge.exe`, `Google\Chrome\Application\chrome.exe`} {
		for _, base := range []string{os.Getenv("ProgramFiles(x86)"), os.Getenv("ProgramFiles"), os.Getenv("LocalAppData")} {
			if p := filepath.Join(base, exe); base != "" {
				if _, err := os.Stat(p); err == nil {
					return p
				}
			}
		}
	}
	return ""
}

func args(url, profile string) []string {
	return []string{"--app=" + url, "--user-data-dir=" + profile, "--window-size=1180,780", "--no-first-run", "--no-default-browser-check", "--disable-sync", "--disable-background-mode"}
}

// window opens the program in its own Edge (or Chrome) window and returns once it is closed.
func window(url, profile string) {
	closed := make(chan struct{})
	p := browser()
	if p == "" {
		exec.Command("rundll32", "url.dll,FileProtocolHandler", url).Start()
		wait(nil)
		return
	}
	t := time.Now()
	c := exec.Command(p, args(url, profile)...)
	if c.Start() != nil {
		exec.Command("rundll32", "url.dll,FileProtocolHandler", url).Start()
		wait(nil)
		return
	}
	go func() {
		c.Wait()
		// a quick exit means Edge handed the page to a window it already had open
		if time.Since(t) > 5*time.Second {
			time.Sleep(time.Second)
			close(closed)
		}
	}()
	wait(closed)
}
