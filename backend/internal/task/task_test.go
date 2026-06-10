package task

import "testing"

func TestCreateInputValidate(t *testing.T) {
	cases := []struct {
		name      string
		in        CreateInput
		wantField string // "" means expect valid
	}{
		{"valid", CreateInput{Title: "Buy milk", Description: "Get two litres"}, ""},
		{"empty title", CreateInput{Title: "  ", Description: "valid desc"}, "title"},
		{"short title", CreateInput{Title: "ab", Description: "valid desc"}, "title"},
		{"empty desc", CreateInput{Title: "Valid title", Description: ""}, "description"},
		{"short desc", CreateInput{Title: "Valid title", Description: "abc"}, "description"},
	}
	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) {
			errs := c.in.Validate()
			if c.wantField == "" {
				if errs != nil {
					t.Fatalf("expected valid, got %v", errs)
				}
				return
			}
			if _, ok := errs[c.wantField]; !ok {
				t.Fatalf("expected error on %q, got %v", c.wantField, errs)
			}
		})
	}
}

func TestUpdateStatusValidate(t *testing.T) {
	if errs := (UpdateStatusInput{Status: "done"}).Validate(); errs != nil {
		t.Fatalf("expected 'done' valid, got %v", errs)
	}
	if errs := (UpdateStatusInput{Status: "archived"}).Validate(); errs == nil {
		t.Fatal("expected 'archived' invalid")
	}
}

func TestStoreCreateAndGet(t *testing.T) {
	s := &MemoryStore{tasks: map[int]Task{}, nextID: 1}
	created := s.Create(CreateInput{Title: "Task one", Description: "First task"})
	if created.ID != 1 {
		t.Fatalf("expected id 1, got %d", created.ID)
	}
	if created.Status != StatusPending {
		t.Fatalf("expected new task pending, got %q", created.Status)
	}
	got, err := s.Get(1)
	if err != nil {
		t.Fatalf("get failed: %v", err)
	}
	if got.Title != "Task one" {
		t.Fatalf("title mismatch: %q", got.Title)
	}
}

func TestStoreUpdateStatusAndNotFound(t *testing.T) {
	s := &MemoryStore{tasks: map[int]Task{}, nextID: 1}
	s.Create(CreateInput{Title: "Task one", Description: "First task"})
	updated, err := s.UpdateStatus(1, StatusDone)
	if err != nil {
		t.Fatalf("update failed: %v", err)
	}
	if updated.Status != StatusDone {
		t.Fatalf("expected done, got %q", updated.Status)
	}
	if _, err := s.Get(999); err != ErrNotFound {
		t.Fatalf("expected ErrNotFound, got %v", err)
	}
}

func TestStoreListPagination(t *testing.T) {
	s := &MemoryStore{tasks: map[int]Task{}, nextID: 1}
	for i := 0; i < 25; i++ {
		s.Create(CreateInput{Title: "Task title", Description: "Some description"})
	}
	p := s.List(1, 20, "")
	if p.Total != 25 {
		t.Fatalf("expected total 25, got %d", p.Total)
	}
	if len(p.Items) != 20 {
		t.Fatalf("expected 20 items on page 1, got %d", len(p.Items))
	}
	if p.TotalPages != 2 {
		t.Fatalf("expected 2 total pages, got %d", p.TotalPages)
	}
	p2 := s.List(2, 20, "")
	if len(p2.Items) != 5 {
		t.Fatalf("expected 5 items on page 2, got %d", len(p2.Items))
	}
}
