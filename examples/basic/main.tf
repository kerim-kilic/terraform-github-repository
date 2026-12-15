# A public repository with Terraform checks from a shared workflow repository required on main.
# Authentication comes from the environment, for example GITHUB_TOKEN, or GITHUB_APP_ID,
# GITHUB_APP_INSTALLATION_ID and GITHUB_APP_PEM_FILE (the key's content) with GITHUB_OWNER.

terraform {
  required_version = ">= 1.11.0"

  required_providers {
    github = {
      source  = "integrations/github"
      version = "~> 6.13"
    }
  }
}

provider "github" {}

module "repository" {
  source = "../.."

  name        = "example-lab"
  description = "Example lab repository."
  topics      = ["terraform", "example"]
  visibility  = "public"

  required_checks = [
    "terraform / format",
    "terraform / validate (.)",
    "terraform / tflint",
  ]

  allowed_action_patterns = ["my-account/*", "hashicorp/setup-terraform@*"]
}

output "html_url" {
  value = module.repository.html_url
}
