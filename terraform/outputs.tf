output "alb_dns_name" {
  value       = module.compute.alb_dns_name
  description = "Public hostname of the service."
}

output "ecr_repository_url" {
  value       = module.compute.ecr_repository_url
  description = "Where to push images."
}
