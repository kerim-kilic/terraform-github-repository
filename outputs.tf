output "name" {
  description = "Name of the repository."
  value       = github_repository.this.name
}

output "full_name" {
  description = "Owner and name, as owner/name."
  value       = github_repository.this.full_name
}

output "html_url" {
  description = "URL of the repository page."
  value       = github_repository.this.html_url
}

output "ssh_clone_url" {
  description = "SSH URL to clone or push to."
  value       = github_repository.this.ssh_clone_url
}

output "node_id" {
  description = "GraphQL node ID of the repository."
  value       = github_repository.this.node_id
}
