// Package httpx holds small, framework-free HTTP helpers so handlers stay
// focused on logic instead of repeating JSON boilerplate.
package httpx

import (
	"encoding/json"
	"net/http"
)

// JSON writes v as a JSON response with the given status code.
func JSON(w http.ResponseWriter, status int, v any) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	if v != nil {
		_ = json.NewEncoder(w).Encode(v)
	}
}

// Error writes a {"error": message} envelope. The Flutter DioClient reads the
// "error" key to surface a message to the user, so this shape is part of the
// contract.
func Error(w http.ResponseWriter, status int, message string) {
	JSON(w, status, map[string]string{"error": message})
}

// ValidationError writes a 422 with the error message plus per-field details.
func ValidationError(w http.ResponseWriter, message string, fields map[string]string) {
	JSON(w, http.StatusUnprocessableEntity, map[string]any{
		"error":   message,
		"details": fields,
	})
}
