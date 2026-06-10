# Task Tracker App

Aplikasi manajemen tugas sederhana yang dibangun dengan **Flutter** (frontend) dan **Go** (backend). Dibuat untuk mendemonstrasikan kemampuan dalam arsitektur aplikasi, state management, integrasi API, dan engineering mindset dalam membangun aplikasi yang scalable dan maintainable.

## Tech Stack

| Layer       | Technology                                |
|-------------|-------------------------------------------|
| Frontend    | Flutter 3.x, Dart 3.x                    |
| State       | Riverpod (StateNotifier + FutureProvider) |
| HTTP Client | Dio                                       |
| Routing     | GoRouter                                  |
| Local Cache | Hive (TTL + stale fallback)               |
| Backend     | Go 1.22 (standard library only, zero dependency) |
| Container   | Docker (multi-stage build, ~5 MB image)   |
| CI          | GitHub Actions                            |

---

## Cara Menjalankan Project

### Prerequisites

- Flutter SDK >= 3.3.0
- Go >= 1.22 **atau** Docker

### Repository Layout

```
task_tracker/
├── mobile/                  # Flutter app (fokus utama)
├── backend/                 # Go API
├── .github/workflows/       # CI pipeline
└── README.md
```

### Step 1 — Jalankan Backend

Backend berjalan di `http://localhost:8000`. Pilih salah satu cara:

**Opsi A — Docker (recommended):**

```bash
cd backend
docker compose up --build
```

**Opsi B — Go toolchain:**

```bash
cd backend
go run ./cmd/server
```

Verifikasi backend berjalan:

```bash
curl http://localhost:8000/api/health
# Response: {"status":"ok"}
```

Backend otomatis terisi 23 sample task saat startup, sehingga daftar task tidak kosong saat pertama kali dibuka dan fitur infinite scroll bisa langsung terlihat.

### Step 2 — Jalankan Flutter App

```bash
cd mobile
flutter pub get
flutter run
```

Konfigurasi base URL ada di `lib/core/constants/api_constants.dart`:

| Target Device    | Base URL                          |
|------------------|-----------------------------------|
| Android Emulator | `http://10.0.2.2:8000/api`        |
| iOS Simulator    | `http://localhost:8000/api`       |
| Chrome (Web)     | `http://localhost:8000/api`       |
| Physical Device  | `http://<IP_LAN>:8000/api`       |

### Step 3 — Jalankan Tests

```bash
# Flutter tests (unit + widget)
cd mobile
flutter test

# Go backend tests
cd backend
go test ./... -v
```

### API Contract

| Method | Endpoint                | Body                        | Response         |
|--------|-------------------------|-----------------------------|------------------|
| GET    | `/api/tasks`            | query: `page`, `limit`, `status` | `{data, meta}` |
| GET    | `/api/tasks/{id}`       | —                           | `{data}`         |
| POST   | `/api/tasks`            | `{title, description}`      | `{data}` (201)   |
| PATCH  | `/api/tasks/{id}/status`| `{status: "done"\|"pending"}` | `{data}`       |
| DELETE | `/api/tasks/{id}`       | —                           | 204              |

Validasi di kedua sisi (client dan server): title wajib 3–100 karakter, description wajib 5–500 karakter, status hanya boleh `pending` atau `done`.

---

## Arsitektur

Pakai layered architecture — empat layer, dependency satu arah dari atas ke bawah:

| Layer          | Isi                                              | Tanggung Jawab                          |
|----------------|--------------------------------------------------|-----------------------------------------|
| `presentation` | screens, widgets, providers, router              | UI dan state management                 |
| `domain`       | TaskRepository (abstract)                        | Kontrak — apa yang bisa dilakukan       |
| `data`         | TaskModel, TaskRemoteDatasource, TaskLocalDatasource, TaskRepositoryImpl | Cara ambil dan simpan data   |
| `core`         | DioClient, AppException, AppTheme, ApiConstants  | Utility yang dipakai lintas layer       |

Presentation cuma kenal `TaskRepository` abstract : gak tau data dari API atau cache. Itu diatur `TaskRepositoryImpl` di data layer. Mau ganti Hive ke SQLite? cukup ubah satu file, UI gak perlu disentuh.

Sengaja gak pakai use case class : dengan satu entity dan empat operasi, use case cuma jadi wrapper `repository.getTasks()`. Nambah file tanpa nambah value. Kalau entity sudah 10+ dan ada logic lintas domain, baru worth ditambahkan.

### Backend

Arsitektur serupa — handler → repository interface → in-memory store. Storage di belakang interface `Repository`, jadi swap ke SQLite/Postgres cukup ganti satu implementasi.

| File                        | Fungsi                                    |
|-----------------------------|-------------------------------------------|
| `cmd/server/main.go`       | Entry point, middleware, graceful shutdown |
| `internal/task/task.go`    | Domain model + validasi                   |
| `internal/task/store.go`   | Interface Repository + in-memory store    |
| `internal/task/handler.go` | HTTP handler                              |
| `internal/task/task_test.go`| Unit test                                |
| `internal/httpx/respond.go`| Helper JSON response                      |
| `Dockerfile`               | Multi-stage build → scratch (~5 MB)       |

---

## State Management

Pakai **Riverpod** dengan dua pattern:

**StateNotifier** untuk task list — state-nya kompleks (loading, loaded + pagination, error, optimistic update). State didefinisikan sealed class supaya Dart 3 `switch` exhaustive — kalau ada state baru tapi belum di-handle di UI, compiler langsung error.

```dart
sealed class TaskListState {}
class TaskListInitial extends TaskListState {}
class TaskListLoading extends TaskListState {}
class TaskListLoaded extends TaskListState {
  final List<TaskModel> tasks;
  final bool hasMore;
  final bool isLoadingMore;
}
class TaskListError extends TaskListState {
  final String message;
}
```

Di UI tinggal switch, semua state wajib ke-cover:

```dart
body: switch (state) {
  TaskListInitial()  => LoadingWidget(),
  TaskListLoading()  => LoadingWidget(),
  TaskListError()    => ErrorStateWidget(),
  TaskListLoaded()   => ListView.builder(...),
},
```

**FutureProvider.family** untuk task detail — one-shot fetch by ID, otomatis handle loading/error/data tanpa boilerplate. Parameter `family` bikin tiap task ID punya cache sendiri.

Semua dependency di-wire deklaratif di satu file (`task_providers.dart`):

```dart
final dioClientProvider = Provider((_) => DioClient());
final taskRemoteDatasourceProvider = Provider((ref) => ...);
final taskLocalDatasourceProvider = Provider((_) => ...);
final taskRepositoryProvider = Provider((ref) => TaskRepositoryImpl(
  remote: ref.read(taskRemoteDatasourceProvider),
  local: ref.read(taskLocalDatasourceProvider),
));
```

Eksplisit, satu tempat, gampang di-override waktu testing.
---

## Alasan Memilih Approach Tertentu

**Riverpod vs Bloc vs Provider** : Bloc terlalu banyak ceremony (Event class terpisah) buat skala satu entity. Provider rawan runtime error kalau posisi di widget tree salah. Riverpod kasih compile-time safety-nya Bloc tapi boilerplate-nya ringan kayak Provider. Dependency wiring juga deklaratif di satu file, gampang di-override waktu testing.

**Dio vs http** : butuh interceptor buat centralized error mapping. Satu DioClient convert semua error jadi typed exception (timeout → `NetworkException`, 404 → `NotFoundException`, 422 → `ValidationException`), jadi UI tinggal tampilkan pesan tanpa mikirin status code.

**Manual serialization vs Freezed** : cuma satu model, gak worth nambah build step. Manual `fromJson`/`toJson`/`copyWith` lebih readable dan nunjukin paham mekaniknya. Freezed baru masuk akal di 5+ model.

**Go buat backend** : zero dependency, compile jadi single binary, Docker image cuma ~5 MB. Di brief juga disebut sebagai bonus point.

**In-memory storage** : brief bilang backend boleh sederhana. Store thread-safe (`sync.RWMutex`) di belakang interface `Repository`, jadi swap ke database tinggal ganti satu implementasi. Di-seed 23 task biar pagination langsung keliatan.

**Cache strategy** : page 1 cache-first biar app kerasa cepat. Network mati? tampilkan stale data, bukan error screen. Page 2+ langsung dari network karena caching semua halaman overkill. Setiap create/update invalidate cache.

**Optimistic update** : toggle status langsung keliatan tanpa nunggu API. Gagal? rollback + snackbar. Buat operasi sesimpel toggle, kecepatan lebih penting daripada strict consistency.

---

## Fitur yang Diimplementasikan

### Main Requirements
- Task List Page — daftar task dari API dengan title, description, status
- Add Task — form dengan validasi client-side dan server-side
- Task Detail Page — detail lengkap dengan timestamp dan toggle status
- Update Status — toggle Done/Pending dengan optimistic update

### UI States
- Loading state — spinner dengan pesan di semua screen
- Empty state — ilustrasi + prompt untuk membuat task pertama
- Error state — pesan error kontekstual + tombol retry
- Loading more — spinner di bawah list saat infinite scroll

### Bonus Points
- [x] Local caching (Hive) dengan TTL dan offline fallback
- [x] Offline support — menampilkan cache saat API unreachable
- [x] Unit test — TaskModel serialization, Go validation, CRUD store
- [x] Widget test — StatusBadge rendering, TaskCard interaction
- [x] Infinite scroll / pagination
- [x] CI sederhana — GitHub Actions (Go test + Flutter test)
- [x] Docker backend — multi-stage build, ~5 MB image
- [x] Golang backend implementation
- [x] Clean reusable widget system — 5 reusable widgets

---

## Testing

| Test File                      | Cakupan                                              |
|--------------------------------|------------------------------------------------------|
| `mobile/test/task_model_test.dart`  | fromJson, toJson, copyWith, equality            |
| `mobile/test/widget_test.dart`      | StatusBadge rendering, TaskCard interaction      |
| `backend/internal/task/task_test.go`| Input validation, CRUD operations, pagination   |

---

## Known Trade-offs

- **Backend in-memory** — data reset saat restart. Disengaja: store di belakang interface, swap ke database cukup satu file.
- **Manual serialization** — bukan Freezed. Disengaja: satu model tidak justify build step tambahan.
- **Tidak ada delete di UI** — API support DELETE, tapi tidak diminta di requirements.


## Demo
https://drive.google.com/file/d/1jFBSI1NzzKgO3b8gXgi5FbN8fuJBl27g/view?usp=sharing