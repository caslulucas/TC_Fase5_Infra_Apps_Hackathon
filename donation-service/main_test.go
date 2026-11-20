package main

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

func TestLivenessHandler(t *testing.T) {
	app := &App{}

	req := httptest.NewRequest(http.MethodGet, "/health/live", nil)
	rec := httptest.NewRecorder()

	app.LivenessHandler(rec, req)

	if rec.Code != http.StatusOK {
		t.Fatalf(
			"expected status %d, got %d",
			http.StatusOK,
			rec.Code,
		)
	}

	expected := `"service":"donation-service"`

	if !strings.Contains(rec.Body.String(), expected) {
		t.Fatalf(
			"expected response body to contain %s, got %s",
			expected,
			rec.Body.String(),
		)
	}
}

func TestLivenessRejectsInvalidMethod(t *testing.T) {
	app := &App{}

	req := httptest.NewRequest(http.MethodPost, "/health/live", nil)
	rec := httptest.NewRecorder()

	app.LivenessHandler(rec, req)

	if rec.Code != http.StatusMethodNotAllowed {
		t.Fatalf(
			"expected status %d, got %d",
			http.StatusMethodNotAllowed,
			rec.Code,
		)
	}
}

func TestCreateDonationRejectsInvalidJSON(t *testing.T) {
	app := &App{}

	req := httptest.NewRequest(
		http.MethodPost,
		"/donations",
		strings.NewReader(`{"ngo_id":`),
	)
	rec := httptest.NewRecorder()

	app.DonationHandler(rec, req)

	if rec.Code != http.StatusBadRequest {
		t.Fatalf(
			"expected status %d, got %d",
			http.StatusBadRequest,
			rec.Code,
		)
	}
}

func TestCreateDonationRejectsInvalidNgoID(t *testing.T) {
	app := &App{}

	body := `{
		"ngo_id": 0,
		"amount": 100.00,
		"donor_name": "Lucas"
	}`

	req := httptest.NewRequest(
		http.MethodPost,
		"/donations",
		strings.NewReader(body),
	)
	rec := httptest.NewRecorder()

	app.DonationHandler(rec, req)

	if rec.Code != http.StatusBadRequest {
		t.Fatalf(
			"expected status %d, got %d",
			http.StatusBadRequest,
			rec.Code,
		)
	}

	if !strings.Contains(rec.Body.String(), "ngo_id") {
		t.Fatalf(
			"expected ngo_id validation error, got %s",
			rec.Body.String(),
		)
	}
}

func TestCreateDonationRejectsInvalidAmount(t *testing.T) {
	app := &App{}

	body := `{
		"ngo_id": 1,
		"amount": 0,
		"donor_name": "Lucas"
	}`

	req := httptest.NewRequest(
		http.MethodPost,
		"/donations",
		strings.NewReader(body),
	)
	rec := httptest.NewRecorder()

	app.DonationHandler(rec, req)

	if rec.Code != http.StatusBadRequest {
		t.Fatalf(
			"expected status %d, got %d",
			http.StatusBadRequest,
			rec.Code,
		)
	}

	if !strings.Contains(rec.Body.String(), "amount") {
		t.Fatalf(
			"expected amount validation error, got %s",
			rec.Body.String(),
		)
	}
}

func TestCreateDonationRejectsEmptyDonorName(t *testing.T) {
	app := &App{}

	body := `{
		"ngo_id": 1,
		"amount": 100.00,
		"donor_name": "   "
	}`

	req := httptest.NewRequest(
		http.MethodPost,
		"/donations",
		strings.NewReader(body),
	)
	rec := httptest.NewRecorder()

	app.DonationHandler(rec, req)

	if rec.Code != http.StatusBadRequest {
		t.Fatalf(
			"expected status %d, got %d",
			http.StatusBadRequest,
			rec.Code,
		)
	}

	if !strings.Contains(rec.Body.String(), "donor_name") {
		t.Fatalf(
			"expected donor_name validation error, got %s",
			rec.Body.String(),
		)
	}
}

func TestDonationHandlerRejectsUnsupportedMethod(t *testing.T) {
	app := &App{}

	req := httptest.NewRequest(http.MethodDelete, "/donations", nil)
	rec := httptest.NewRecorder()

	app.DonationHandler(rec, req)

	if rec.Code != http.StatusMethodNotAllowed {
		t.Fatalf(
			"expected status %d, got %d",
			http.StatusMethodNotAllowed,
			rec.Code,
		)
	}
}
