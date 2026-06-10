package task

import (
	"encoding/json"
	"net/http"
	"strconv"

	"task-tracker-api/internal/httpx"
)

const (
	defaultLimit = 20
	maxLimit     = 100
)

// Handler holds the dependencies for the task HTTP endpoints.
type Handler struct {
	repo Repository
}

// NewHandler wires a Handler to a Repository.
func NewHandler(repo Repository) *Handler {
	return &Handler{repo: repo}
}

// Register attaches all task routes to the given mux. Go 1.22's pattern syntax
// (method + path with {id} wildcards) removes the need for a third-party router.
func (h *Handler) Register(mux *http.ServeMux) {
	mux.HandleFunc("GET /api/tasks", h.list)
	mux.HandleFunc("POST /api/tasks", h.create)
	mux.HandleFunc("GET /api/tasks/{id}", h.show)
	mux.HandleFunc("PATCH /api/tasks/{id}/status", h.updateStatus)
	mux.HandleFunc("DELETE /api/tasks/{id}", h.delete)
}

func (h *Handler) list(w http.ResponseWriter, r *http.Request) {
	page := atoiDefault(r.URL.Query().Get("page"), 1)
	if page < 1 {
		page = 1
	}
	limit := atoiDefault(r.URL.Query().Get("limit"), defaultLimit)
	if limit < 1 {
		limit = defaultLimit
	}
	if limit > maxLimit {
		limit = maxLimit
	}

	status := r.URL.Query().Get("status")
	if status != "" && status != StatusPending && status != StatusDone {
		status = "" // ignore unknown filters rather than erroring
	}

	p := h.repo.List(page, limit, status)
	httpx.JSON(w, http.StatusOK, map[string]any{
		"data": p.Items,
		"meta": map[string]int{
			"total":      p.Total,
			"page":       p.Page,
			"limit":      p.Limit,
			"totalPages": p.TotalPages,
		},
	})
}

func (h *Handler) show(w http.ResponseWriter, r *http.Request) {
	id, ok := parseID(w, r)
	if !ok {
		return
	}
	t, err := h.repo.Get(id)
	if err != nil {
		httpx.Error(w, http.StatusNotFound, "Task not found")
		return
	}
	httpx.JSON(w, http.StatusOK, map[string]any{"data": t})
}

func (h *Handler) create(w http.ResponseWriter, r *http.Request) {
	var in CreateInput
	if err := decodeJSON(r, &in); err != nil {
		httpx.Error(w, http.StatusBadRequest, "Invalid JSON body")
		return
	}
	if errs := in.Validate(); errs != nil {
		httpx.ValidationError(w, "Validation failed", errs)
		return
	}
	t := h.repo.Create(in)
	httpx.JSON(w, http.StatusCreated, map[string]any{"data": t})
}

func (h *Handler) updateStatus(w http.ResponseWriter, r *http.Request) {
	id, ok := parseID(w, r)
	if !ok {
		return
	}
	var in UpdateStatusInput
	if err := decodeJSON(r, &in); err != nil {
		httpx.Error(w, http.StatusBadRequest, "Invalid JSON body")
		return
	}
	if errs := in.Validate(); errs != nil {
		httpx.ValidationError(w, "Validation failed", errs)
		return
	}
	t, err := h.repo.UpdateStatus(id, in.Status)
	if err != nil {
		httpx.Error(w, http.StatusNotFound, "Task not found")
		return
	}
	httpx.JSON(w, http.StatusOK, map[string]any{"data": t})
}

func (h *Handler) delete(w http.ResponseWriter, r *http.Request) {
	id, ok := parseID(w, r)
	if !ok {
		return
	}
	if err := h.repo.Delete(id); err != nil {
		httpx.Error(w, http.StatusNotFound, "Task not found")
		return
	}
	w.WriteHeader(http.StatusNoContent)
}

// --- helpers ---

func parseID(w http.ResponseWriter, r *http.Request) (int, bool) {
	id, err := strconv.Atoi(r.PathValue("id"))
	if err != nil {
		httpx.Error(w, http.StatusNotFound, "Task not found")
		return 0, false
	}
	return id, true
}

func decodeJSON(r *http.Request, v any) error {
	defer r.Body.Close()
	dec := json.NewDecoder(r.Body)
	dec.DisallowUnknownFields()
	return dec.Decode(v)
}

func atoiDefault(s string, def int) int {
	if s == "" {
		return def
	}
	n, err := strconv.Atoi(s)
	if err != nil {
		return def
	}
	return n
}
