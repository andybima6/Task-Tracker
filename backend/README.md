# Task Tracker API (Go)

A small, dependency-free backend for the Task Tracker Flutter app, written in Go
using only the standard library. It is a drop-in replacement for the Laravel
backend: same routes, same `{ "data": ... }` / `{ "error": ... }` envelopes, same
`snake_case` timestamps — so the Flutter client runs unchanged.

## Why this exists

The Flutter app is the focus of the test; the backend just needs to be correct
and simple. Go's standard library covers everything required here:

- **Routing** — Go 1.22's `http.ServeMux` matches method + path patterns
  (`GET /api/tasks/{id}`), so no third-party router is needed.
- **Storage** — an in-memory, mutex-guarded store behind a `Repository`
  interface. Swapping in SQLite/Postgres later means implementing one interface;
  nothing else changes. Data resets on restart, which is acceptable for a demo
  backend and keeps the image to a single static binary with no volume to manage.
- **Zero dependencies** — `go.mod` has no `require` block, so builds are fast and
  reproducible and the container has nothing to patch.

## Project structure

```
backend-go/
├── cmd/server/main.go        # entrypoint: wiring, middleware, graceful shutdown
├── internal/task/
│   ├── task.go               # domain model + validation rules
│   ├── store.go              # Repository interface + in-memory implementation
│   ├── handler.go            # HTTP handlers (presentation)
│   └── task_test.go          # unit tests for validation + store
├── internal/httpx/respond.go # JSON / error response helpers
├── Dockerfile                # multi-stage build -> scratch (~5 MB image)
├── docker-compose.yml
└── go.mod
```

## Run locally

```bash
cd backend-go
go run ./cmd/server        # listens on :8000
go test ./...              # run unit tests
```

## Run with Docker

```bash
cd backend-go
docker compose up --build  # http://localhost:8000
```

The multi-stage build compiles a static binary (`CGO_ENABLED=0`) and copies it
into a `scratch` image, producing a container of roughly 5 MB with no OS layer.

## API contract

Base URL: `http://localhost:8000/api`

| Method | Path                  | Body                          | Success      |
|--------|-----------------------|-------------------------------|--------------|
| GET    | `/tasks`              | —  (`?page=&limit=&status=`)  | 200 `{data, meta}` |
| GET    | `/tasks/{id}`        | —                             | 200 `{data}` |
| POST   | `/tasks`             | `{title, description}`        | 201 `{data}` |
| PATCH  | `/tasks/{id}/status` | `{status}`                    | 200 `{data}` |
| DELETE | `/tasks/{id}`        | —                             | 204          |
| GET    | `/health`            | —                             | 200 `{status}` |

### Task shape

```json
{
  "id": 1,
  "title": "Set up project repository",
  "description": "Initialise git and push the first commit.",
  "status": "pending",
  "created_at": "2026-06-10T12:00:00Z",
  "updated_at": "2026-06-10T12:00:00Z"
}
```

### Validation (mirrors the Flutter client; the API is the source of truth)

- `title`: required, 3–100 characters
- `description`: required, 5–500 characters
- `status`: must be `pending` or `done`

### Errors

```json
{ "error": "Task not found" }                       // 404
{ "error": "Validation failed", "details": { ... } } // 422
{ "error": "Invalid JSON body" }                     // 400
```

The Flutter `DioClient` reads the `error` key, maps 404 → `NotFoundException` and
422 → `ValidationException`, and surfaces the message in the UI.

## Connecting the Flutter app

`mobile/lib/core/constants/api_constants.dart` already points at
`http://localhost:8000/api`. For an Android emulator use `http://10.0.2.2:8000/api`.
No other changes are required.
