# Build stage
FROM golang:1.21-alpine AS builder

WORKDIR /app

# Install git and ca-certificates
RUN apk add --no-cache git ca-certificates

# Copy go mod files
COPY go.mod go.sum ./

# Download dependencies
RUN go mod download

# Copy source code
COPY . .

# Build the application
RUN CGO_ENABLED=0 GOOS=linux go build -a -installsuffix cgo -o server ./cmd/server

# Final stage
FROM alpine:latest

# Install ca-certificates for HTTPS requests
RUN apk --no-cache add ca-certificates

WORKDIR /root/

# Copy the binary from builder stage
COPY --from=builder /app/server .

# Copy schema file
COPY --from=builder /app/schema.sql .

# Expose port
EXPOSE 8080

# Set default environment variables
ENV PORT=8080
ENV VERSION=1.0.0
ENV HEARTBEAT_INTERVAL=30s
ENV DATABASE_URL=postgres://postgres:password@postgres:5432/websocket_db?sslmode=disable

# Run the binary
CMD ["./server"]
