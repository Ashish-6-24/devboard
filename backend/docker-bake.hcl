variable "TAG" {
  default = "dev"
}

variable "REGISTRY" {
  default = "ghcr.io/<your-org>/devboard-backend"
}

group "default" {
  targets = ["backend"]
}

target "backend" {
  context    = "."
  dockerfile = "Dockerfile"
  target     = "runner"
  tags       = ["${REGISTRY}:${TAG}"]
  # platforms = ["linux/amd64", "linux/arm64"]
  attest = [
    "type=provenance,mode=max",
    "type=sbom",
  ]
}
