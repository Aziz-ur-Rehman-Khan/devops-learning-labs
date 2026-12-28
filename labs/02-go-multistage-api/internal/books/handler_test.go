package books

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

func newServer() *http.ServeMux {
	mux := http.NewServeMux()
	Routes(mux, NewStore())
	return mux
}

func do(t *testing.T, h http.Handler, method, path, body string) *httptest.ResponseRecorder {
	t.Helper()
	req := httptest.NewRequest(method, path, strings.NewReader(body))
	rec := httptest.NewRecorder()
	h.ServeHTTP(rec, req)
	return rec
}

func TestCRUD(t *testing.T) {
	h := newServer()

	if rec := do(t, h, "POST", "/books", `{"title":"The Phoenix Project","author":"Gene Kim","year":2013}`); rec.Code != http.StatusCreated {
		t.Fatalf("create: got %d, body %s", rec.Code, rec.Body)
	}
	if rec := do(t, h, "GET", "/books/1", ""); rec.Code != http.StatusOK || !strings.Contains(rec.Body.String(), "Phoenix") {
		t.Fatalf("get: got %d, body %s", rec.Code, rec.Body)
	}
	if rec := do(t, h, "PUT", "/books/1", `{"title":"The Unicorn Project","author":"Gene Kim"}`); rec.Code != http.StatusOK {
		t.Fatalf("update: got %d", rec.Code)
	}
	if rec := do(t, h, "DELETE", "/books/1", ""); rec.Code != http.StatusNoContent {
		t.Fatalf("delete: got %d", rec.Code)
	}
	if rec := do(t, h, "GET", "/books/1", ""); rec.Code != http.StatusNotFound {
		t.Fatalf("get after delete: got %d", rec.Code)
	}
}

func TestValidation(t *testing.T) {
	h := newServer()
	cases := []struct {
		name, method, path, body string
		want                     int
	}{
		{"missing author", "POST", "/books", `{"title":"x"}`, http.StatusUnprocessableEntity},
		{"bad json", "POST", "/books", `{`, http.StatusBadRequest},
		{"bad id", "GET", "/books/abc", "", http.StatusBadRequest},
		{"wrong method", "PATCH", "/books/1", "", http.StatusMethodNotAllowed},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			if rec := do(t, h, tc.method, tc.path, tc.body); rec.Code != tc.want {
				t.Fatalf("got %d, want %d", rec.Code, tc.want)
			}
		})
	}
}

func TestConcurrentCreates(t *testing.T) {
	s := NewStore()
	done := make(chan struct{})
	for i := 0; i < 50; i++ {
		go func() {
			_, _ = s.Create(Book{Title: "t", Author: "a"})
			done <- struct{}{}
		}()
	}
	for i := 0; i < 50; i++ {
		<-done
	}
	if got := len(s.List()); got != 50 {
		t.Fatalf("got %d books, want 50", got)
	}
}
