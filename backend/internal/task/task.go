package task

import (
	"strings"
	"time"
)

// Status is the lifecycle state of a Task. Only two values are valid; the
// Flutter client renders anything that isn't "done" as Pending, but the API
// stays strict so bad data never reaches storage.
const (
	StatusPending = "pending"
	StatusDone    = "done"
)

// Task is the core domain entity. JSON tags use snake_case to match the
// contract the Flutter app already consumes (created_at / updated_at).
type Task struct {
	ID          int       `json:"id"`
	Title       string    `json:"title"`
	Description string    `json:"description"`
	Status      string    `json:"status"`
	CreatedAt   time.Time `json:"created_at"`
	UpdatedAt   time.Time `json:"updated_at"`
}

// CreateInput is the accepted payload for creating a task.
type CreateInput struct {
	Title       string `json:"title"`
	Description string `json:"description"`
}

// UpdateStatusInput is the accepted payload for changing a task's status.
type UpdateStatusInput struct {
	Status string `json:"status"`
}

// FieldErrors maps a field name to a human-readable validation message.
type FieldErrors map[string]string

// Validate mirrors the client-side rules in add_task_screen.dart so the API is
// the single source of truth and never trusts the client. Returns nil when the
// input is valid.
func (in CreateInput) Validate() FieldErrors {
	errs := FieldErrors{}

	title := strings.TrimSpace(in.Title)
	switch {
	case title == "":
		errs["title"] = "Title is required"
	case len(title) < 3:
		errs["title"] = "Title must be at least 3 characters"
	case len(title) > 100:
		errs["title"] = "Title must not exceed 100 characters"
	}

	desc := strings.TrimSpace(in.Description)
	switch {
	case desc == "":
		errs["description"] = "Description is required"
	case len(desc) < 5:
		errs["description"] = "Description must be at least 5 characters"
	case len(desc) > 500:
		errs["description"] = "Description must not exceed 500 characters"
	}

	if len(errs) == 0 {
		return nil
	}
	return errs
}

// Validate ensures the status transition target is a known value.
func (in UpdateStatusInput) Validate() FieldErrors {
	if in.Status != StatusPending && in.Status != StatusDone {
		return FieldErrors{"status": "Status must be either 'pending' or 'done'"}
	}
	return nil
}
