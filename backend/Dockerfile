# ---- build stage ----
FROM golang:1.22-alpine AS build
WORKDIR /src

# Copy module file first to leverage Docker layer caching. There are no external
# dependencies, so this stays empty, but the pattern is correct for when there are.
COPY go.mod ./
RUN go mod download

COPY . .
# CGO disabled -> a fully static binary that runs on scratch with no libc.
RUN CGO_ENABLED=0 GOOS=linux go build -trimpath -ldflags="-s -w" -o /bin/server ./cmd/server

# ---- runtime stage ----
FROM scratch
COPY --from=build /bin/server /server
EXPOSE 8000
ENV PORT=8000
ENTRYPOINT ["/server"]
