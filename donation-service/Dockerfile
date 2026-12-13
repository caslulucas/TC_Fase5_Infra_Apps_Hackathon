FROM golang:1.26-alpine AS builder

WORKDIR /src

COPY go.mod go.sum ./

RUN go mod download

COPY main.go observability.go logging.go ./

RUN CGO_ENABLED=0 GOOS=linux GOARCH=amd64 \
    go build \
    -trimpath \
    -ldflags="-s -w" \
    -o /out/donation-service .

FROM alpine:3.24

RUN apk upgrade --no-cache \
    && apk add --no-cache ca-certificates \
    && addgroup -S appgroup \
    && adduser -S -G appgroup appuser

WORKDIR /app

COPY --from=builder /out/donation-service /app/donation-service

USER appuser

EXPOSE 8082

ENTRYPOINT ["/app/donation-service"]
