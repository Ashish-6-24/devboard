# syntax=docker/dockerfile:1

# --- Base images (override or bump versions/digests in one place) ---
ARG GO_BUILDER_IMAGE=cgr.dev/chainguard/go:latest-dev
ARG GO_BUILDER_DIGEST=sha256:c7139c28eaa31c9234d5b99901d2ad2f625d02a977b40e1035963bbf46004d09
ARG RUNTIME_IMAGE=cgr.dev/chainguard/static:latest
ARG RUNTIME_DIGEST=sha256:9616212efb30553fb3426d2ce6dc82ff0c0199b209052683a76401331b654b80

FROM ${GO_BUILDER_IMAGE}@${GO_BUILDER_DIGEST} AS builder-base
FROM ${RUNTIME_IMAGE}@${RUNTIME_DIGEST} AS runner-base

# --------------------------------------------------------------------------------
# Builder stage: compile static Go binary with cached modules & build cache
# --------------------------------------------------------------------------------
FROM builder-base AS builder

WORKDIR /src

COPY --link go.mod go.sum ./
RUN --mount=type=cache,target=/go/pkg/mod \
    go mod download

COPY --link . .
RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    mkdir -p /out && \
    CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/devboard-backend .

# --------------------------------------------------------------------------------
# Runner stage: distroless static image (no shell, no package manager, non-root)
# --------------------------------------------------------------------------------
FROM runner-base AS runner

WORKDIR /app

COPY --link --from=builder /out/devboard-backend /app/devboard-backend

USER 65532:65532

EXPOSE 8080

ENTRYPOINT ["/app/devboard-backend"]
