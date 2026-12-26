variable "TAG" {
  default = "dev"
}

variable "REGISTRY" {
  default = "ghcr.io/<your-org>/devboard-frontend"
}

variable "VITE_OTEL_ENABLED" {
  default = "false"
}

variable "VITE_OTEL_ENVIRONMENT" {
  default = "dev"
}

variable "VITE_APP_VERSION" {
  default = "dev"
}

group "default" {
  targets = ["frontend"]
}

target "frontend" {
  context    = "."
  dockerfile = "Dockerfile"
  target     = "runner"
  tags       = ["${REGISTRY}:${TAG}"]
  args = {
    VITE_OTEL_ENABLED     = "${VITE_OTEL_ENABLED}"
    VITE_OTEL_ENVIRONMENT = "${VITE_OTEL_ENVIRONMENT}"
    VITE_APP_VERSION      = "${VITE_APP_VERSION}"
  }
  # platforms = ["linux/amd64", "linux/arm64"]
  attest = [
    "type=provenance,mode=max",
    "type=sbom",
  ]
}
