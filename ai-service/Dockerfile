# syntax=docker/dockerfile:1

# --- Base images (override or bump versions/digests in one place) ---
ARG PYTHON_BUILDER_IMAGE=cgr.dev/chainguard/python:latest-dev
ARG PYTHON_BUILDER_DIGEST=sha256:5e91a3834913ff4e251b9ed79c1a9bb80e8bfb85c1a931a7f6955c49bdbb704b
ARG PYTHON_RUNTIME_IMAGE=cgr.dev/chainguard/python:latest
ARG PYTHON_RUNTIME_DIGEST=sha256:5e04c143c732c2d329d4602ecda2a8939ec5f4928109e55e4f468fb45ec3fa5b

FROM ${PYTHON_BUILDER_IMAGE}@${PYTHON_BUILDER_DIGEST} AS builder-base
FROM ${PYTHON_RUNTIME_IMAGE}@${PYTHON_RUNTIME_DIGEST} AS runner-base

#--------------------------------------------------------------------------------
# Builder stage: create venv & install hashed wheels with cached pip downloads
# --------------------------------------------------------------------------------
FROM builder-base AS builder

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PATH="/home/nonroot/venv/bin:${PATH}"

# /home/nonroot is already owned by nonroot (65532:65532); mkdir before WORKDIR keeps it non-root.
RUN mkdir -p /home/nonroot/src
WORKDIR /home/nonroot/src

# Create an isolated virtualenv so only runtime packages are copied to runner.
RUN python -m venv /home/nonroot/venv

# Copy lockfile first so app code changes never re-run pip install.
COPY --link --chown=65532:65532 requirements.lock ./
RUN --mount=type=cache,target=/home/nonroot/.cache/pip,uid=65532,gid=65532 \
    pip install --require-hashes --only-binary :all: -r requirements.lock

# Drift guard: fail the build if opentelemetry-bootstrap expects a package
# missing from requirements.lock (POSIX/distroless-safe, no bash required).
RUN python -c "\
import subprocess; \
out = subprocess.check_output(['opentelemetry-bootstrap', '-a', 'requirements'], text=True); \
reqs = [l.split('==')[0].split('>=')[0].split('~=')[0].strip() for l in out.splitlines() if l.strip()]; \
subprocess.check_call(['pip', 'show', *reqs], stdout=subprocess.DEVNULL) if reqs else None"

# Remove pip from the runtime venv (not needed at runtime; eliminates vendored pip/_vendor/bom.cdx.json CVEs).
RUN pip uninstall -y pip

COPY --link --chown=65532:65532 app ./app

# -----------------------------------------------------------------------------
# Runner stage: distroless Python image (no shell, no apk/apt/curl, non-root)
# ------------------------------------------------------------------------------
FROM runner-base AS runner

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/home/nonroot/venv/bin:${PATH}"

WORKDIR /app

COPY --link --from=builder --chown=65532:65532 /home/nonroot/venv /home/nonroot/venv
COPY --link --from=builder --chown=65532:65532 /home/nonroot/src/app ./app

USER 65532:65532

EXPOSE 3005

HEALTHCHECK --interval=10s --timeout=3s --retries=5 \
    CMD ["python", "-c", "import urllib.request; urllib.request.urlopen('http://127.0.0.1:3005/health', timeout=2)"]

# --threads 32: gthread holds a thread for a whole SSE stream; a full pool blocks /health.
ENTRYPOINT ["opentelemetry-instrument"]
CMD ["gunicorn", "--bind", "0.0.0.0:3005", "--workers", "1", "--threads", "32", "--timeout", "600", "--access-logfile", "-", "--error-logfile", "-", "app.main:app"]
