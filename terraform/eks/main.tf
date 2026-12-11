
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

locals {
  cluster_name = "java-devops-eks"

  common_tags = {
    Project     = "java-devops"
    Environment = "dev"
    ManagedBy   = "Terraform"
  }
}

# Create VPC and networking
module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "6.8.0"

  name = "${local.cluster_name}-vpc"
  cidr = "10.20.0.0/16"

  azs = [
    "ap-south-2a",
    "ap-south-2b"
  ]

  private_subnets = [
    "10.20.1.0/24",
    "10.20.2.0/24"
  ]

  public_subnets = [
    "10.20.101.0/24",
    "10.20.102.0/24"
  ]

  enable_nat_gateway = true
  single_nat_gateway = true

  enable_dns_hostnames = true
  enable_dns_support   = true

  public_subnet_tags = {
    "kubernetes.io/role/elb" = "1"
  }

  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = "1"
  }

  tags = local.common_tags
}

# Create EKS cluster
module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "21.30.2"

  name               = local.cluster_name
  kubernetes_version = "1.37"

  vpc_id = module.vpc.vpc_id

  subnet_ids = module.vpc.private_subnets

  control_plane_subnet_ids = module.vpc.private_subnets

  # Allow API access from our DevOps EC2 server only
  endpoint_public_access  = true
  endpoint_private_access = true

  endpoint_public_access_cidrs = [
    "16.112.44.145/32"
  ]

  # Give the Terraform IAM role cluster administrator access
  enable_cluster_creator_admin_permissions = true

  # Kubernetes addons
  addons = {
    coredns = {}

    eks-pod-identity-agent = {
      before_compute = true
    }

    kube-proxy = {}

    vpc-cni = {
      before_compute = true
    }
  }

  # Managed worker node group
  eks_managed_node_groups = {
    general = {
      name = "java-devops-workers"

      ami_type       = "AL2023_x86_64_STANDARD"
      instance_types = ["t3.medium"]

      min_size     = 1
      max_size     = 2
      desired_size = 2

      disk_size     = 30
      capacity_type = "ON_DEMAND"
    }
  }

  tags = local.common_tags
}

# Outputs
output "cluster_name" {
  value = module.eks.cluster_name
}

output "cluster_endpoint" {
  value = module.eks.cluster_endpoint
}

output "cluster_version" {
  value = module.eks.cluster_version
}

output "vpc_id" {
  value = module.vpc.vpc_id
}

output "worker_subnets" {
  value = module.vpc.private_subnets
}
