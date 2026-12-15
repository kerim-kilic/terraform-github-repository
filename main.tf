locals {
  public   = var.visibility == "public"
  rulesets = local.public && var.enable_rulesets
}

# Public on purpose: these are portfolio repositories, and on GitHub Free rulesets only work on public ones.
#trivy:ignore:AVD-GIT-0001
resource "github_repository" "this" {
  name         = var.name
  description  = var.description
  homepage_url = var.homepage_url
  topics       = var.topics
  visibility   = var.visibility

  has_issues      = var.has_issues
  has_wiki        = false
  has_projects    = false
  has_discussions = false

  allow_merge_commit     = contains(var.merge_methods, "merge")
  allow_squash_merge     = contains(var.merge_methods, "squash")
  allow_rebase_merge     = contains(var.merge_methods, "rebase")
  allow_auto_merge       = false
  allow_update_branch    = false
  delete_branch_on_merge = false # a long-lived dev branch merged into main must survive the merge

  web_commit_signoff_required = false

  # Created empty: the first files arrive with the first push.
  auto_init = false

  # Secret scanning and push protection: free on public repositories, GitHub Advanced Security on private ones.
  dynamic "security_and_analysis" {
    for_each = local.public ? [1] : []
    content {
      secret_scanning {
        status = "enabled"
      }
      secret_scanning_push_protection {
        status = "enabled"
      }
    }
  }

  # Two guards against losing a repository: Terraform refuses any plan that destroys it, and if that guard is ever
  # removed, destroy archives the repository instead of deleting it.
  archive_on_destroy = true

  lifecycle {
    prevent_destroy = true
  }
}

resource "github_branch_default" "this" {
  count = var.default_branch == null ? 0 : 1

  repository = github_repository.this.name
  branch     = var.default_branch
}

# Dependabot alerts for vulnerable dependencies.
resource "github_repository_vulnerability_alerts" "this" {
  repository = github_repository.this.name
  enabled    = true
}

# Pull requests that update vulnerable dependencies. Needs the alerts first.
resource "github_repository_dependabot_security_updates" "this" {
  repository = github_repository_vulnerability_alerts.this.repository
  enabled    = true
}

# Only GitHub's own actions and the listed patterns may run, and a workflow may not ask for more than it is given.
resource "github_actions_repository_permissions" "this" {
  repository           = github_repository.this.name
  enabled              = true
  allowed_actions      = "selected"
  sha_pinning_required = var.require_sha_pinning

  allowed_actions_config {
    github_owned_allowed = true
    verified_allowed     = false
    patterns_allowed     = var.allowed_action_patterns
  }
}

# The workflow token can read the repository, nothing more, and Actions can't approve pull requests.
resource "github_workflow_repository_permissions" "this" {
  repository                       = github_repository.this.name
  default_workflow_permissions     = "read"
  can_approve_pull_request_reviews = false
}

# The protected branch: no deletion, no force push, changes only through a pull request whose required checks pass.
# No approvals required: built for a single maintainer.
resource "github_repository_ruleset" "branch" {
  count = local.rulesets ? 1 : 0

  repository  = github_repository.this.name
  name        = "main"
  target      = "branch"
  enforcement = "active"

  conditions {
    ref_name {
      include = [var.protected_branch]
      exclude = []
    }
  }

  rules {
    deletion         = true
    non_fast_forward = true

    pull_request {
      required_approving_review_count   = 0
      dismiss_stale_reviews_on_push     = false
      require_code_owner_review         = false
      require_last_push_approval        = false
      required_review_thread_resolution = false
      allowed_merge_methods             = var.merge_methods
    }

    dynamic "required_status_checks" {
      for_each = length(var.required_checks) > 0 ? [1] : []
      content {
        strict_required_status_checks_policy = false
        do_not_enforce_on_create             = false

        dynamic "required_check" {
          for_each = var.required_checks
          content {
            context        = required_check.value
            integration_id = var.required_checks_integration_id
          }
        }
      }
    }
  }
}

# Release tags can't be moved or deleted, so a commit SHA or tag a caller pins keeps meaning the same code.
resource "github_repository_ruleset" "release_tags" {
  count = local.rulesets && var.release_tag_pattern != null ? 1 : 0

  repository  = github_repository.this.name
  name        = "releases"
  target      = "tag"
  enforcement = "active"

  conditions {
    ref_name {
      include = [var.release_tag_pattern]
      exclude = []
    }
  }

  rules {
    deletion = true
    update   = true
  }
}
