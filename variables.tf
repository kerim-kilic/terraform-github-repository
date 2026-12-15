variable "name" {
  description = "Name of the repository."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9._-]{1,100}$", var.name))
    error_message = "Use letters, digits, '.', '_' or '-', at most 100 characters."
  }
}

variable "description" {
  description = "Short description shown on the repository page."
  type        = string
  default     = null
}

variable "homepage_url" {
  description = "Website shown next to the description, for example the article that goes with a lab."
  type        = string
  default     = null
}

variable "topics" {
  description = "Topics shown on the repository page. Lower case, digits and hyphens, at most 50 characters each."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for t in var.topics : can(regex("^[a-z0-9][a-z0-9-]{0,49}$", t))])
    error_message = "Each topic starts with a lower-case letter or digit and holds only lower-case letters, digits and hyphens (at most 50)."
  }
}

variable "visibility" {
  description = <<-EOT
    "public" or "private". On GitHub Free, rulesets, secret scanning and push protection only work on public
    repositories, so this module only creates them when the repository is public.
  EOT
  type        = string
  default     = "private"

  validation {
    condition     = contains(["public", "private"], var.visibility)
    error_message = "visibility must be \"public\" or \"private\"."
  }
}

variable "has_issues" {
  description = "Turn on Issues."
  type        = bool
  default     = true
}

variable "merge_methods" {
  description = <<-EOT
    How pull requests may be merged: any of "merge", "squash" and "rebase". Used for both the repository settings and
    the pull request rule on the protected branch, so the two can't disagree.
  EOT
  type        = list(string)
  default     = ["merge"]

  validation {
    condition     = length(var.merge_methods) > 0 && alltrue([for m in var.merge_methods : contains(["merge", "squash", "rebase"], m)])
    error_message = "merge_methods needs at least one of \"merge\", \"squash\" and \"rebase\", and nothing else."
  }
}

variable "default_branch" {
  description = <<-EOT
    Branch to make the default. Leave null on a new, empty repository: the branch must exist first. The default branch
    is the first branch pushed, so set this after the first push when that wasn't the branch you want.
  EOT
  type        = string
  default     = null
}

variable "protected_branch" {
  description = "Branch the branch ruleset protects. \"~DEFAULT_BRANCH\" follows whatever the default branch is."
  type        = string
  default     = "~DEFAULT_BRANCH"
}

variable "enable_rulesets" {
  description = <<-EOT
    Create the branch and tag rulesets (only ever on a public repository). Set false on a new public repository until
    its first branches are pushed: a ruleset on the default branch would otherwise block the first pushes.
  EOT
  type        = bool
  default     = true
}

variable "required_checks" {
  description = <<-EOT
    Status check names that must pass before a pull request into the protected branch can merge, exactly as GitHub
    shows them, for example "terraform / format". They can be set before the checks have ever run.
  EOT
  type        = list(string)
  default     = []
}

variable "required_checks_integration_id" {
  description = "App the required checks must come from. 15368 is GitHub Actions. Null accepts the check from any source."
  type        = number
  default     = 15368
}

variable "release_tag_pattern" {
  description = "Tags that can't be moved or deleted once pushed, as a ref pattern. Null for no tag ruleset."
  type        = string
  default     = "refs/tags/v*"
}

variable "allowed_action_patterns" {
  description = <<-EOT
    Actions and reusable workflows allowed besides GitHub's own (actions/* and github/*), as patterns such as
    "my-account/*" or "hashicorp/setup-terraform@*". Everything else is blocked.
  EOT
  type        = list(string)
  default     = []
}

variable "require_sha_pinning" {
  description = "Require every action and reusable workflow to be pinned to a full commit SHA."
  type        = bool
  default     = false
}
