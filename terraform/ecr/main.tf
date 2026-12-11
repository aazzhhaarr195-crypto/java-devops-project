terraform {
  required_version = ">= 1.5.7"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75.0"
    }
  }
}

provider "aws" {
  region = "ap-south-2"
}

resource "aws_ecr_repository" "java_app" {
  name                 = "java-devops-app"
  image_tag_mutability = "IMMUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = {
    Name        = "java-devops-app"
    Environment = "dev"
    Project     = "java-devops"
    ManagedBy   = "Terraform"
  }
}

output "ecr_repository_url" {
  value = aws_ecr_repository.java_app.repository_url
}

output "ecr_repository_arn" {
  value = aws_ecr_repository.java_app.arn
}
