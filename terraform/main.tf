terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 5.50" }
  }

  # Configure your remote state before first apply.
  # backend "s3" {
  #   bucket         = "alextod-tfstate"
  #   key            = "ecs-demo/terraform.tfstate"
  #   region         = "eu-central-1"
  #   dynamodb_table = "alextod-tflock"
  #   encrypt        = true
  # }
}

provider "aws" {
  region = var.region
  default_tags {
    tags = {
      Project = "ecs-demo"
      Owner   = "alex-tod"
      IaC     = "terraform"
    }
  }
}

module "network" {
  source = "./modules/network"
  name   = var.name
  cidr   = "10.20.0.0/16"
  azs    = ["${var.region}a", "${var.region}b"]
}

module "data" {
  source             = "./modules/data"
  name               = var.name
  vpc_id             = module.network.vpc_id
  private_subnet_ids = module.network.private_subnet_ids
  db_password        = var.db_password
}

module "compute" {
  source             = "./modules/compute"
  name               = var.name
  vpc_id             = module.network.vpc_id
  public_subnet_ids  = module.network.public_subnet_ids
  private_subnet_ids = module.network.private_subnet_ids
  image_tag          = var.image_tag
  database_url       = module.data.database_url
}
