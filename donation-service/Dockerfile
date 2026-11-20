FROM golang:1.26-alpine AS builder

WORKDIR /src

COPY go.mod go.sum ./

RUN go mod download

COPY main.go ./

RUN CGO_ENABLED=0 GOOS=linux GOARCH=amd64 \
    go build \
    -trimpath \
    -ldflags="-s -w" \
    -o /out/donation-service .

FROM alpine:3.23

RUN addgroup -S appgroup \
    && adduser -S -G appgroup appuser \
    && apk add --no-cache ca-certificates

WORKDIR /app

COPY --from=builder /out/donation-service /app/donation-service

USER appuser

EXPOSE 8082

ENTRYPOINT ["/app/donation-service"]
