// Package books holds the domain model and an in-memory, concurrency-safe store.
package books

import (
	"errors"
	"sort"
	"sync"
)

// ErrNotFound is returned when a book id does not exist.
var ErrNotFound = errors.New("book not found")

// Book is the resource served by the API.
type Book struct {
	ID     int    `json:"id"`
	Title  string `json:"title"`
	Author string `json:"author"`
	Year   int    `json:"year,omitempty"`
}

// Validate reports whether the required fields are present.
func (b Book) Validate() error {
	if b.Title == "" || b.Author == "" {
		return errors.New("title and author are required")
	}
	return nil
}

// Store is an in-memory book store guarded by a RWMutex.
type Store struct {
	mu     sync.RWMutex
	nextID int
	items  map[int]Book
}

// NewStore returns an empty store.
func NewStore() *Store {
	return &Store{nextID: 1, items: make(map[int]Book)}
}

// List returns all books ordered by id.
func (s *Store) List() []Book {
	s.mu.RLock()
	defer s.mu.RUnlock()
	out := make([]Book, 0, len(s.items))
	for _, b := range s.items {
		out = append(out, b)
	}
	sort.Slice(out, func(i, j int) bool { return out[i].ID < out[j].ID })
	return out
}

// Get returns one book.
func (s *Store) Get(id int) (Book, error) {
	s.mu.RLock()
	defer s.mu.RUnlock()
	b, ok := s.items[id]
	if !ok {
		return Book{}, ErrNotFound
	}
	return b, nil
}

// Create stores a new book and assigns its id.
func (s *Store) Create(b Book) (Book, error) {
	if err := b.Validate(); err != nil {
		return Book{}, err
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	b.ID = s.nextID
	s.nextID++
	s.items[b.ID] = b
	return b, nil
}

// Update replaces an existing book.
func (s *Store) Update(id int, b Book) (Book, error) {
	if err := b.Validate(); err != nil {
		return Book{}, err
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	if _, ok := s.items[id]; !ok {
		return Book{}, ErrNotFound
	}
	b.ID = id
	s.items[id] = b
	return b, nil
}

// Delete removes a book.
func (s *Store) Delete(id int) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	if _, ok := s.items[id]; !ok {
		return ErrNotFound
	}
	delete(s.items, id)
	return nil
}
