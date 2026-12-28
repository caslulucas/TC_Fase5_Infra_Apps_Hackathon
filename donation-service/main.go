package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"log"
	"log/slog"
	"net/http"
	"os"
	"strings"
	"time"

	"github.com/aws/aws-sdk-go/aws"
	"github.com/aws/aws-sdk-go/aws/credentials"
	"github.com/aws/aws-sdk-go/aws/session"
	"github.com/aws/aws-sdk-go/service/sqs"
	_ "github.com/jackc/pgx/v5/stdlib"
	"github.com/joho/godotenv"

	"go.opentelemetry.io/otel"
	"go.opentelemetry.io/otel/codes"
	"go.opentelemetry.io/otel/propagation"
	"go.opentelemetry.io/otel/trace"
)

type Donation struct {
	ID        int       `json:"id"`
	NgoID     int       `json:"ngo_id"`
	Amount    float64   `json:"amount"`
	DonorName string    `json:"donor_name"`
	Status    string    `json:"status"`
	CreatedAt time.Time `json:"created_at"`
}

type App struct {
	DB          *sql.DB
	SqsSvc      *sqs.SQS
	SqsQueueURL string
}

func recordSpanError(span trace.Span, err error) {
	if err == nil {
		return
	}

	span.RecordError(err)
	span.SetStatus(codes.Error, "operation failed")
}

func main() {
	_ = godotenv.Load()

	ctx := context.Background()

	shutdown, err := configureObservability(ctx)
	if err != nil {
		log.Fatalf(
			"Erro ao configurar OpenTelemetry: %v",
			err,
		)
	}

	defer func() {
		shutdownCtx, cancel := context.WithTimeout(
			context.Background(),
			10*time.Second,
		)
		defer cancel()

		if err := shutdown(shutdownCtx); err != nil {
			log.Printf(
				"Erro ao encerrar OpenTelemetry: %v",
				err,
			)
		}
	}()

	port := os.Getenv("PORT")
	if port == "" {
		port = "8082"
	}

	dbURL := os.Getenv("DATABASE_URL")
	if dbURL == "" {
		log.Fatal("DATABASE_URL é obrigatória")
	}

	db, err := sql.Open("pgx", dbURL)
	if err != nil {
		log.Fatalf(
			"Erro ao configurar conexão com banco de dados: %v",
			err,
		)
	}

	defer func() {
		if err := db.Close(); err != nil {
			log.Printf(
				"Erro ao fechar conexão com banco de dados: %v",
				err,
			)
		}
	}()

	if err := db.Ping(); err != nil {
		log.Fatalf(
			"Erro ao conectar ao banco de dados: %v",
			err,
		)
	}

	log.Println("Conectado ao PostgreSQL (donation-service).")

	sqsSvc, queueURL := configureSQS()

	app := &App{
		DB:          db,
		SqsSvc:      sqsSvc,
		SqsQueueURL: queueURL,
	}

	mux := http.NewServeMux()

	mux.HandleFunc("/health", app.HealthHandler)
	mux.HandleFunc("/health/live", app.LivenessHandler)
	mux.HandleFunc("/health/ready", app.ReadinessHandler)
	mux.HandleFunc("/donations", app.DonationHandler)

	handler := instrumentHTTP(mux)

	server := &http.Server{
		Addr:              ":" + port,
		Handler:           handler,
		ReadHeaderTimeout: 5 * time.Second,
		ReadTimeout:       10 * time.Second,
		WriteTimeout:      10 * time.Second,
		IdleTimeout:       60 * time.Second,
	}

	log.Println("donation-service iniciado")

	if err := server.ListenAndServe(); err != nil &&
		!errors.Is(err, http.ErrServerClosed) {
		log.Printf("Erro ao iniciar servidor HTTP: %v", err)
	}
}

func configureSQS() (*sqs.SQS, string) {
	queueURL := os.Getenv("AWS_SQS_URL")
	region := os.Getenv("AWS_REGION")
	endpoint := os.Getenv("AWS_SQS_ENDPOINT")

	if queueURL == "" {
		log.Println(
			"AWS_SQS_URL não definida. Integração com SQS desativada.",
		)
		return nil, ""
	}

	if region == "" {
		region = "us-east-1"
	}

	config := aws.NewConfig().WithRegion(region)

	if endpoint != "" {
		config = config.
			WithEndpoint(endpoint).
			WithCredentials(
				credentials.NewStaticCredentials(
					"test",
					"test",
					"",
				),
			)

		log.Println("Endpoint SQS customizado configurado.")
	}

	sess, err := session.NewSession(config)
	if err != nil {
		log.Printf(
			"Falha ao configurar sessão AWS SQS: %v",
			err,
		)
		return nil, ""
	}

	log.Println("Integração com SQS ativada.")

	return sqs.New(sess), queueURL
}

func (a *App) HealthHandler(
	w http.ResponseWriter,
	r *http.Request,
) {
	a.LivenessHandler(w, r)
}

func (a *App) LivenessHandler(
	w http.ResponseWriter,
	r *http.Request,
) {
	if r.Method != http.MethodGet {
		writeJSON(
			w,
			http.StatusMethodNotAllowed,
			map[string]string{
				"error": "Método não permitido",
			},
		)
		return
	}

	writeJSON(
		w,
		http.StatusOK,
		map[string]string{
			"status":  "ok",
			"service": "donation-service",
		},
	)
}

func (a *App) ReadinessHandler(
	w http.ResponseWriter,
	r *http.Request,
) {
	if r.Method != http.MethodGet {
		writeJSON(
			w,
			http.StatusMethodNotAllowed,
			map[string]string{
				"error": "Método não permitido",
			},
		)
		return
	}

	if err := a.DB.PingContext(r.Context()); err != nil {
		log.Printf("PostgreSQL indisponível: %v", err)

		writeJSON(
			w,
			http.StatusServiceUnavailable,
			map[string]string{
				"status":     "not_ready",
				"service":    "donation-service",
				"postgresql": "unavailable",
			},
		)
		return
	}

	writeJSON(
		w,
		http.StatusOK,
		map[string]string{
			"status":     "ready",
			"service":    "donation-service",
			"postgresql": "ok",
		},
	)
}

func (a *App) DonationHandler(
	w http.ResponseWriter,
	r *http.Request,
) {
	switch r.Method {
	case http.MethodPost:
		a.createDonation(w, r)

	case http.MethodGet:
		a.listDonations(w, r)

	default:
		writeJSON(
			w,
			http.StatusMethodNotAllowed,
			map[string]string{
				"error": "Método não permitido",
			},
		)
	}
}

func (a *App) createDonation(
	w http.ResponseWriter,
	r *http.Request,
) {
	var d Donation

	decoder := json.NewDecoder(r.Body)
	decoder.DisallowUnknownFields()

	if err := decoder.Decode(&d); err != nil {
		writeJSON(
			w,
			http.StatusBadRequest,
			map[string]string{
				"error": "Payload inválido",
			},
		)
		return
	}

	d.DonorName = strings.TrimSpace(d.DonorName)

	if d.NgoID <= 0 {
		writeJSON(
			w,
			http.StatusBadRequest,
			map[string]string{
				"error": "ngo_id deve ser maior que zero",
			},
		)
		return
	}

	if d.Amount <= 0 {
		writeJSON(
			w,
			http.StatusBadRequest,
			map[string]string{
				"error": "amount deve ser maior que zero",
			},
		)
		return
	}

	if d.DonorName == "" {
		writeJSON(
			w,
			http.StatusBadRequest,
			map[string]string{
				"error": "donor_name é obrigatório",
			},
		)
		return
	}

	d.Status = "APPROVED"

	ctx, span := startDBSpan(r.Context(), "INSERT")

	err := a.DB.QueryRowContext(
		ctx,
		`INSERT INTO donations
		(ngo_id, amount, donor_name, status)
		VALUES ($1, $2, $3, $4)
		RETURNING id, created_at`,
		d.NgoID,
		d.Amount,
		d.DonorName,
		d.Status,
	).Scan(&d.ID, &d.CreatedAt)

	recordSpanError(span, err)
	span.End()

	if err != nil {
		logWithTrace(
			r.Context(),
			slog.LevelError,
			"Falha ao registrar doação no PostgreSQL",
			"operation", "INSERT",
			"error", err.Error(),
		)

		writeJSON(
			w,
			http.StatusInternalServerError,
			map[string]string{
				"error": "Erro interno",
			},
		)
		return
	}

	logWithTrace(
		r.Context(),
		slog.LevelInfo,
		"Doação registrada com sucesso",
		"donation_id", d.ID,
		"ngo_id", d.NgoID,
		"status", d.Status,
	)

	if a.SqsSvc != nil && a.SqsQueueURL != "" {
		// A goroutine recebe um contexto que preserva
		// o trace, mas não herda o cancelamento HTTP.
		eventCtx := context.WithoutCancel(r.Context())

		go a.sendNotificationEvent(eventCtx, d)
	}

	writeJSON(w, http.StatusCreated, d)
}

func (a *App) listDonations(
	w http.ResponseWriter,
	r *http.Request,
) {
	ctx, span := startDBSpan(r.Context(), "SELECT")
	defer span.End()

	rows, err := a.DB.QueryContext(
		ctx,
		`SELECT id, ngo_id, amount, donor_name, status, created_at
		FROM donations
		ORDER BY id DESC`,
	)

	if err != nil {
		recordSpanError(span, err)

		logWithTrace(
			ctx,
			slog.LevelError,
			"Falha ao consultar doações no PostgreSQL",
			"operation", "SELECT",
			"error", err.Error(),
		)

		writeJSON(
			w,
			http.StatusInternalServerError,
			map[string]string{
				"error": "Erro interno",
			},
		)
		return
	}

	defer func() {
		if err := rows.Close(); err != nil {
			log.Printf(
				"Erro ao fechar resultado da consulta: %v",
				err,
			)
		}
	}()

	donations := []Donation{}

	for rows.Next() {
		var d Donation

		if err := rows.Scan(
			&d.ID,
			&d.NgoID,
			&d.Amount,
			&d.DonorName,
			&d.Status,
			&d.CreatedAt,
		); err != nil {
			recordSpanError(span, err)

			log.Printf("Erro ao ler doação: %v", err)

			writeJSON(
				w,
				http.StatusInternalServerError,
				map[string]string{
					"error": "Erro interno",
				},
			)
			return
		}

		donations = append(donations, d)
	}

	if err := rows.Err(); err != nil {
		recordSpanError(span, err)

		log.Printf(
			"Erro durante leitura das doações: %v",
			err,
		)

		writeJSON(
			w,
			http.StatusInternalServerError,
			map[string]string{
				"error": "Erro interno",
			},
		)
		return
	}

	logWithTrace(
		r.Context(),
		slog.LevelInfo,
		"Consulta de doações concluída",
		"operation", "list_donations",
	)

	writeJSON(w, http.StatusOK, donations)
}

func (a *App) sendNotificationEvent(
	parentCtx context.Context,
	d Donation,
) {
	ctx, cancel := detachedTraceContext(parentCtx)
	defer cancel()

	ctx, span := startSQSSpan(ctx)
	defer span.End()

	body, err := json.Marshal(d)
	if err != nil {
		recordSpanError(span, err)

		log.Printf(
			"Falha ao serializar evento da doação %d: %v",
			d.ID,
			err,
		)
		return
	}

	// Propaga o trace por meio dos atributos SQS.
	carrier := propagation.MapCarrier{}

	otel.GetTextMapPropagator().Inject(ctx, carrier)

	messageAttributes := make(
		map[string]*sqs.MessageAttributeValue,
	)

	for key, value := range carrier {
		messageAttributes[key] = &sqs.MessageAttributeValue{
			DataType:    aws.String("String"),
			StringValue: aws.String(value),
		}
	}

	_, err = a.SqsSvc.SendMessageWithContext(
		ctx,
		&sqs.SendMessageInput{
			MessageBody:       aws.String(string(body)),
			QueueUrl:          aws.String(a.SqsQueueURL),
			MessageAttributes: messageAttributes,
		},
	)

	if err != nil {
		recordSpanError(span, err)

		logWithTrace(
			ctx,
			slog.LevelError,
			"Falha ao publicar evento SQS",
			"donation_id", d.ID,
			"operation", "SendMessage",
			"error", err.Error(),
		)
		return
	}

	logWithTrace(
		ctx,
		slog.LevelInfo,
		"Evento SQS publicado com sucesso",
		"donation_id", d.ID,
		"operation", "SendMessage",
	)
}

func writeJSON(
	w http.ResponseWriter,
	status int,
	payload interface{},
) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)

	if err := json.NewEncoder(w).Encode(payload); err != nil {
		log.Printf(
			"Erro ao gerar resposta JSON: %v",
			err,
		)
	}
}
