variable "TAG" {
  default = "dev"
}

variable "REGISTRY" {
  default = "ashish0624/devboard-ai-service"
}

group "default" {
  targets = ["ai-service"]
}

target "ai-service" {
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
