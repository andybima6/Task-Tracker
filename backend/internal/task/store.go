package task

import (
	"errors"
	"sort"
	"strings"
	"sync"
	"time"
)

// ErrNotFound dikembalikan ketika id task tidak ditemukan.
var ErrNotFound = errors.New("task not found")

// Page berisi sepotong daftar task plus metadata paginasi, meniru bentuk
// paginator Laravel agar datasource Flutter yang sudah ada tetap jalan tanpa
// perlu diubah.
type Page struct {
	Items      []Task
	Total      int
	Page       int
	Limit      int
	TotalPages int
}

// Repository adalah kontrak penyimpanan. Mengganti in-memory store dengan SQLite
// atau Postgres nanti cukup dengan mengimplementasikan interface ini — bagian
// lain tidak perlu berubah.
type Repository interface {
	List(page, limit int, status string) Page
	Get(id int) (Task, error)
	Create(in CreateInput) Task
	UpdateStatus(id int, status string) (Task, error)
	Delete(id int) error
}

// MemoryStore adalah Repository in-memory yang aman terhadap akses konkuren.
// Data di-seed saat startup dan hilang ketika restart — masih wajar di sini
// karena brief menyatakan backend bukan fokus utama dan boleh sederhana.
type MemoryStore struct {
	mu     sync.RWMutex
	tasks  map[int]Task
	nextID int
}

// NewMemoryStore mengembalikan store yang sudah diisi contoh task agar daftar
// tidak kosong saat pertama dibuka. Seed-nya lebih dari satu halaman (>20)
// supaya fitur infinite-scroll di klien bisa langsung didemokan.
func NewMemoryStore() *MemoryStore {
	s := &MemoryStore{tasks: make(map[int]Task), nextID: 1}
	seed := []CreateInput{
		{Title: "Siapkan repositori proyek", Description: "Inisialisasi git dan push commit pertama ke GitHub."},
		{Title: "Buat halaman daftar task", Description: "Tampilkan task dari API lengkap dengan state loading dan kosong."},
		{Title: "Tulis README", Description: "Dokumentasikan cara menjalankan, arsitektur, dan pilihan state management."},
		{Title: "Tambahkan validasi form", Description: "Validasi field judul dan deskripsi di halaman tambah task."},
		{Title: "Terapkan error handling", Description: "Petakan error jaringan dan server menjadi pesan yang ramah."},
		{Title: "Tambahkan pull-to-refresh", Description: "Biar pengguna bisa menyegarkan daftar dengan menarik ke bawah."},
		{Title: "Simpan task secara lokal", Description: "Cache halaman pertama di Hive untuk akses offline."},
		{Title: "Tambahkan optimistic update", Description: "Tampilkan perubahan status seketika dengan rollback bila gagal."},
		{Title: "Bangun halaman detail", Description: "Tampilkan task lengkap dengan timestamp dan tombol ubah status."},
		{Title: "Perbagus badge status", Description: "Beri warna berbeda untuk status done dan pending."},
		{Title: "Tulis unit test", Description: "Cakup serialisasi model dan in-memory store."},
		{Title: "Tulis widget test", Description: "Pastikan kartu task dan badge ter-render dengan benar."},
		{Title: "Bungkus backend dengan Docker", Description: "Dockerfile multi-stage yang menghasilkan image kecil."},
		{Title: "Tambahkan workflow CI", Description: "Jalankan test backend dan Flutter setiap kali push."},
		{Title: "Tangani empty state", Description: "Tampilkan pesan bantuan saat belum ada task."},
		{Title: "Tambahkan infinite scroll", Description: "Muat halaman berikutnya otomatis menjelang dasar daftar."},
		{Title: "Tinjau konvensi penamaan", Description: "Jaga konsistensi nama file dan identifier antar layer."},
		{Title: "Dokumentasikan kontrak API", Description: "Daftar setiap endpoint beserta bentuk request dan response."},
		{Title: "Uji fallback offline", Description: "Pastikan task dari cache muncul saat API tak terjangkau."},
		{Title: "Rapikan state loading", Description: "Pakai spinner yang konsisten di semua layar."},
		{Title: "Rekam demo", Description: "Ambil rekaman layar singkat untuk alur-alur utama."},
		{Title: "Bersih-bersih akhir", Description: "Hapus artifact build dan file nyasar sebelum submit."},
		{Title: "Siapkan submission", Description: "Push ke GitHub dan lampirkan rekaman demo."},
	}
	for _, in := range seed {
		s.Create(in)
	}
	// Tandai task pertama sebagai done agar daftar awal terlihat lebih realistis.
	if t, ok := s.tasks[1]; ok {
		t.Status = StatusDone
		s.tasks[1] = t
	}
	return s
}

func (s *MemoryStore) List(page, limit int, status string) Page {
	s.mu.RLock()
	defer s.mu.RUnlock()

	filtered := make([]Task, 0, len(s.tasks))
	for _, t := range s.tasks {
		if status == "" || t.Status == status {
			filtered = append(filtered, t)
		}
	}

	// Urutkan dari yang terbaru, mengikuti orderBy created_at desc ala Laravel.
	sort.Slice(filtered, func(i, j int) bool {
		if filtered[i].CreatedAt.Equal(filtered[j].CreatedAt) {
			return filtered[i].ID > filtered[j].ID
		}
		return filtered[i].CreatedAt.After(filtered[j].CreatedAt)
	})

	total := len(filtered)
	totalPages := 0
	if total > 0 {
		totalPages = (total + limit - 1) / limit
	}

	start := (page - 1) * limit
	if start > total {
		start = total
	}
	end := start + limit
	if end > total {
		end = total
	}

	return Page{
		Items:      filtered[start:end],
		Total:      total,
		Page:       page,
		Limit:      limit,
		TotalPages: totalPages,
	}
}

func (s *MemoryStore) Get(id int) (Task, error) {
	s.mu.RLock()
	defer s.mu.RUnlock()
	t, ok := s.tasks[id]
	if !ok {
		return Task{}, ErrNotFound
	}
	return t, nil
}

func (s *MemoryStore) Create(in CreateInput) Task {
	s.mu.Lock()
	defer s.mu.Unlock()
	now := time.Now().UTC()
	t := Task{
		ID:          s.nextID,
		Title:       strings.TrimSpace(in.Title),
		Description: strings.TrimSpace(in.Description),
		Status:      StatusPending,
		CreatedAt:   now,
		UpdatedAt:   now,
	}
	s.tasks[t.ID] = t
	s.nextID++
	return t
}

func (s *MemoryStore) UpdateStatus(id int, status string) (Task, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	t, ok := s.tasks[id]
	if !ok {
		return Task{}, ErrNotFound
	}
	t.Status = status
	t.UpdatedAt = time.Now().UTC()
	s.tasks[id] = t
	return t, nil
}

func (s *MemoryStore) Delete(id int) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	if _, ok := s.tasks[id]; !ok {
		return ErrNotFound
	}
	delete(s.tasks, id)
	return nil
}
