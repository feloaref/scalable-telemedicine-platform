module "network" {
  source = "./modules/network"

  name     = var.project_name
  vpc_cidr = var.vpc_cidr
  az_count = 2
}

# Security group of the load balancer: the internet can reach port 80
module "alb_sg" {
  source = "./modules/security-group"

  name        = "${var.project_name}-alb"
  description = "Public HTTP to the load balancer"
  vpc_id      = module.network.vpc_id

  ingress_rules = {
    http = {
      description = "HTTP from anywhere"
      port        = 80
      cidr_ipv4   = "0.0.0.0/0"
    }
  }
}

# Security group of the instances: only the ALB reaches the app port,
# and SSH only from the CIDRs you list
module "app_sg" {
  source = "./modules/security-group"

  name        = "${var.project_name}-app"
  description = "App port from the ALB, SSH from allowed IPs"
  vpc_id      = module.network.vpc_id

  ingress_rules = merge(
    {
      app = {
        description                  = "App port from the ALB"
        port                         = var.app_port
        referenced_security_group_id = module.alb_sg.id
      }
    },
    {
      for cidr in var.ssh_allowed_cidrs : "ssh-${replace(cidr, "/[./]/", "-")}" => {
        description = "SSH from ${cidr}"
        port        = 22
        cidr_ipv4   = cidr
      }
    }
  )
}

# Database: only the app instances can reach port 5432
module "rds_sg" {
  source = "./modules/security-group"

  name        = "${var.project_name}-rds"
  description = "Postgres from the app security group only"
  vpc_id      = module.network.vpc_id

  ingress_rules = {
    postgres = {
      description                  = "Postgres from the app instances"
      port                         = 5432
      referenced_security_group_id = module.app_sg.id
    }
  }
}

module "rds" {
  source = "./modules/rds"

  name               = var.project_name
  subnet_ids         = module.network.private_subnet_ids
  security_group_ids = [module.rds_sg.id]
  engine_version     = var.db_engine_version
  instance_class     = var.db_instance_class
  allocated_storage  = var.db_allocated_storage
  db_name            = var.db_name
  db_user            = var.db_user
  db_password        = var.db_password
}

module "s3" {
  source = "./modules/s3"

  name = var.project_name
}

module "alb" {
  source = "./modules/alb"

  name              = var.project_name
  vpc_id            = module.network.vpc_id
  subnet_ids        = module.network.public_subnet_ids
  security_group_id = module.alb_sg.id
  target_port       = var.app_port
}

module "compute" {
  source = "./modules/compute"

  name               = var.project_name
  instance_type      = var.instance_type
  key_name           = var.key_name
  subnet_ids         = module.network.public_subnet_ids
  security_group_ids = [module.app_sg.id]
  target_group_arns  = [module.alb.target_group_arn]

  min_size         = var.asg_min
  desired_capacity = var.asg_desired
  max_size         = var.asg_max
  cpu_target       = var.cpu_target

  repo_url    = var.repo_url
  repo_branch = var.repo_branch
  db_host     = module.rds.address
  db_name     = var.db_name
  db_user     = var.db_user
  db_password = var.db_password
  jwt_secret  = var.jwt_secret

  s3_bucket_name = module.s3.bucket_name
  s3_bucket_arn  = module.s3.bucket_arn
  region         = var.region
}