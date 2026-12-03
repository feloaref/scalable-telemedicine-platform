output "app_url" {
  description = "Public URL of the app (give this to the instructor)"
  value       = "http://${module.alb.dns_name}"
}

output "vpc_id" {
  value = module.network.vpc_id
}

output "autoscaling_group_name" {
  value = module.compute.asg_name
}

output "db_endpoint" {
  description = "RDS hostname (private, only reachable from the app instances)"
  value       = module.rds.address
}

output "bucket_name" {
  description = "S3 bucket for the app files"
  value       = module.s3.bucket_name
}