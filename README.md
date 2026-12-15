# terraform-github-repository

A Terraform module that creates a GitHub repository, or adopts an existing one, with the same settings every time:
features, merge methods, a protected branch with required checks, protected release tags, an Actions allow list, a
read-only workflow token, Dependabot, secret scanning and push protection.

It is written for a single maintainer with personal, mostly public repositories on GitHub Free, and uses the
[`integrations/github`](https://registry.terraform.io/providers/integrations/github/latest) provider.

## What it sets

| Area | Setting |
|---|---|
| Features | Issues on (configurable); Wiki, Projects and Discussions off |
| Merging | Only the methods in `merge_methods` (default: merge commits); branches aren't deleted after a merge, so a long-lived `dev` branch survives |
| Branch ruleset `main` | On `protected_branch` (default: the default branch): no deletion, no force push, pull request with 0 approvals, `required_checks` must pass |
| Tag ruleset `releases` | On `release_tag_pattern` (default `refs/tags/v*`): tags can't be moved or deleted |
| Actions | Only GitHub's own actions and `allowed_action_patterns` may run; SHA pinning optional |
| Workflow token | Read-only; Actions can't approve pull requests |
| Dependabot | Alerts and security updates on |
| Secret scanning | Secret scanning and push protection on |
| Guard rails | `prevent_destroy`, and `archive_on_destroy` in case that guard is ever removed |

**Public repositories only, on GitHub Free:** rulesets, secret scanning and push protection only take effect on
public repositories (or need a paid plan). This module creates them only when `visibility = "public"`, so a private
repository applies cleanly and gets them the day it turns public.

## Usage

```hcl
module "my_lab" {
  source = "git::https://github.com/kerim-kilic/terraform-github-repository.git?ref=<commit SHA>" # vX.Y.Z

  name        = "my-lab"
  description = "Lab that goes with an article."
  topics      = ["aws", "terraform"]
  visibility  = "public"

  required_checks = [
    "terraform / format",
    "terraform / validate (.)",
    "secrets / gitleaks",
  ]

  allowed_action_patterns = ["my-account/*", "hashicorp/setup-terraform@*"]
}
```

A working caller is in [`examples/basic`](examples/basic). Pin the module to a commit SHA: release tags are protected,
but a SHA is the reference that can never change.

### A new repository

1. Apply with `visibility = "private"` and no `default_branch`. The repository is created empty. (Creating it public
   instead? Set `enable_rulesets = false` until step 3: a ruleset on the default branch would block the first pushes.)
2. Push the first branch. GitHub makes the first branch pushed the default; if that isn't the one you want, set
   `default_branch` and apply again.
3. When the checks have run and their names match `required_checks`, set `visibility = "public"` and apply: the
   rulesets, secret scanning and push protection are created in the same run.

### An existing repository

Adopt it with an `import` block, then read the plan before you apply: every difference is a setting that has drifted.

```hcl
import {
  to = module.my_lab.github_repository.this
  id = "my-lab"
}
```

Changing `required_checks` must go together with the workflow change in that repository. A required check that never
reports blocks every pull request.

## Authentication

The module doesn't configure the provider. A GitHub App installed on only the repositories it manages is the
narrowest option: it needs the **Administration** (read and write) repository permission, plus **Metadata** (read),
which GitHub adds itself. Keep the App's private key outside any repository.

## Not covered

The provider can't manage these today, so they stay manual: CodeQL default setup, private vulnerability reporting,
release immutability, and approval of workflow runs from outside contributors.

<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default |
|---|---|---|---|
| `name` | Name of the repository. | `string` | required |
| `description` | Short description shown on the repository page. | `string` | `null` |
| `homepage_url` | Website shown next to the description. | `string` | `null` |
| `topics` | Topics shown on the repository page. | `list(string)` | `[]` |
| `visibility` | `"public"` or `"private"`. | `string` | `"private"` |
| `has_issues` | Turn on Issues. | `bool` | `true` |
| `merge_methods` | Any of `"merge"`, `"squash"` and `"rebase"`. | `list(string)` | `["merge"]` |
| `default_branch` | Branch to make the default; null leaves it alone. | `string` | `null` |
| `protected_branch` | Branch the branch ruleset protects. | `string` | `"~DEFAULT_BRANCH"` |
| `enable_rulesets` | Create the rulesets (public repositories only); false until the first pushes. | `bool` | `true` |
| `required_checks` | Check names that must pass before a pull request can merge. | `list(string)` | `[]` |
| `required_checks_integration_id` | App the checks must come from (15368 = GitHub Actions); null for any. | `number` | `15368` |
| `release_tag_pattern` | Tags that can't be moved or deleted; null for no tag ruleset. | `string` | `"refs/tags/v*"` |
| `allowed_action_patterns` | Actions allowed besides GitHub's own. | `list(string)` | `[]` |
| `require_sha_pinning` | Require actions to be pinned to a full commit SHA. | `bool` | `false` |

## Outputs

| Name | Description |
|---|---|
| `name` | Name of the repository. |
| `full_name` | Owner and name, as owner/name. |
| `html_url` | URL of the repository page. |
| `ssh_clone_url` | SSH URL to clone or push to. |
| `node_id` | GraphQL node ID of the repository. |
<!-- END_TF_DOCS -->

## Licence

[MIT](LICENSE)
