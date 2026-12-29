# Core Terraform lint ruleset (naming, unused declarations, version pins).
plugin "terraform" {
  enabled = true
  preset  = "recommended"
}

# Azure-specific rules for azurerm resources and AKS configs.
plugin "azurerm" {
  enabled = true
  version = "0.28.0"
  source  = "github.com/terraform-linters/tflint-ruleset-azurerm"
}

rule "terraform_required_version" {
  enabled = true
}

rule "terraform_required_providers" {
  enabled = true
}

rule "terraform_unused_declarations" {
  enabled = true
}

rule "terraform_naming_convention" {
  enabled = true
}

# Outputs are already documented inline in outputs.tf.
rule "terraform_documented_outputs" {
  enabled = false
}
