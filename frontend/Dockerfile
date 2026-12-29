# syntax=docker/dockerfile:1

# --- Base images (override or bump versions/digests in one place) ---
ARG NODE_BUILDER_IMAGE=cgr.dev/chainguard/node:latest-dev
ARG NODE_BUILDER_DIGEST=sha256:43a76755b3e89cec4b18bb98b923c49d74b09e9f654358360295197b42f02c6d
ARG NODE_RUNTIME_IMAGE=cgr.dev/chainguard/node:latest
ARG NODE_RUNTIME_DIGEST=sha256:707831aeb4f176a0acc04436a846375386fed235be646d51828ba1cce53afa52

FROM ${NODE_BUILDER_IMAGE}@${NODE_BUILDER_DIGEST} AS builder-base
FROM ${NODE_RUNTIME_IMAGE}@${NODE_RUNTIME_DIGEST} AS runner-base

# -----------------------------------------------------------------------------
# Builder stage: install locked deps with cache mount & build Vite bundle
# ------------------------------------------------------------------------------
FROM builder-base AS builder

# /home/node is already owned by node (65532:65532); mkdir before WORKDIR keeps it non-root.
RUN mkdir -p /home/node/app
WORKDIR /home/node/app

# Copy manifests first so source edits don't invalidate npm ci cache.
COPY --link --chown=65532:65532 package.json package-lock.json ./
RUN --mount=type=cache,target=/home/node/.npm,uid=65532,gid=65532 \
    npm ci --ignore-scripts --legacy-peer-deps

COPY --link --chown=65532:65532 . .

# Browser tracing is baked in at build time (Vite replaces import.meta.env).
# Kept after npm ci so version/env bumps never re-install dependencies.
ARG VITE_OTEL_ENABLED=false
ARG VITE_OTEL_ENVIRONMENT=dev
ARG VITE_APP_VERSION=dev
ENV VITE_OTEL_ENABLED=${VITE_OTEL_ENABLED} \
    VITE_OTEL_ENVIRONMENT=${VITE_OTEL_ENVIRONMENT} \
    VITE_APP_VERSION=${VITE_APP_VERSION}

RUN npm run build

# ------------------------------------------------------------------------------
# Runner stage: distroless Node image (no shell, no npm/apk, non-root)
# Keeps node + node_modules to run `vite preview` and proxy /api -> backend:8080
# ------------------------------------------------------------------------------
FROM runner-base AS runner

WORKDIR /app

COPY --link --from=builder /home/node/app/dist ./dist
COPY --link --from=builder /home/node/app/node_modules ./node_modules
COPY --link --from=builder /home/node/app/vite.preview.config.js ./vite.config.js

USER 65532:65532

EXPOSE 4173

ENTRYPOINT ["node", "--no-warnings"]
CMD ["./node_modules/.bin/vite", "preview", "--host", "0.0.0.0", "--port", "4173"]
