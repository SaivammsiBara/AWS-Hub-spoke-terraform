data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  project = var.project_tag
  azs     = slice(data.aws_availability_zones.available.names, 0, 2)

  vpcs = {
    production = {
      name = "Production"
      cidr = "10.0.0.0/16"
      subnets = {
        "Private-1" = {
          cidr_block        = "10.0.1.0/24"
          availability_zone = local.azs[0]
        }
        "Private-2" = {
          cidr_block        = "10.0.2.0/24"
          availability_zone = local.azs[1]
        }
      }
    }
    development = {
      name = "Development"
      cidr = "10.1.0.0/16"
      subnets = {
        "Private-1" = {
          cidr_block        = "10.1.1.0/24"
          availability_zone = local.azs[0]
        }
        "Private-2" = {
          cidr_block        = "10.1.2.0/24"
          availability_zone = local.azs[1]
        }
      }
    }
    shared_services = {
      name = "Shared-Services"
      cidr = "10.2.0.0/16"
      subnets = {
        "Private-1" = {
          cidr_block        = "10.2.1.0/24"
          availability_zone = local.azs[0]
        }
        "Private-2" = {
          cidr_block        = "10.2.2.0/24"
          availability_zone = local.azs[1]
        }
      }
    }
  }

  spokes = ["production", "development"]

  instances = {
    production_1 = {
      vpc          = "production"
      subnet_index = 0
      name         = "Production-EC2-1"
    }
    production_2 = {
      vpc          = "production"
      subnet_index = 1
      name         = "Production-EC2-2"
    }
    development_1 = {
      vpc          = "development"
      subnet_index = 0
      name         = "Development-EC2-1"
    }
    development_2 = {
      vpc          = "development"
      subnet_index = 1
      name         = "Development-EC2-2"
    }
    shared_services_1 = {
      vpc          = "shared_services"
      subnet_index = 0
      name         = "Shared-Services-EC2-1"
    }
    shared_services_2 = {
      vpc          = "shared_services"
      subnet_index = 1
      name         = "Shared-Services-EC2-2"
    }
  }

  cross_vpc_icmp_rules = {
    production_from_shared = {
      target      = "production"
      source_cidr = module.vpc["shared_services"].cidr_block
      description = "Allow ICMP from Shared Services"
    }
    development_from_shared = {
      target      = "development"
      source_cidr = module.vpc["shared_services"].cidr_block
      description = "Allow ICMP from Shared Services"
    }
    shared_from_production = {
      target      = "shared_services"
      source_cidr = module.vpc["production"].cidr_block
      description = "Allow ICMP from Production"
    }
    shared_from_development = {
      target      = "shared_services"
      source_cidr = module.vpc["development"].cidr_block
      description = "Allow ICMP from Development"
    }
  }
}

module "vpc" {
  for_each = local.vpcs
  source   = "../../modules/network"

  name       = each.value.name
  cidr_block = each.value.cidr
  subnets    = each.value.subnets

  tags = {
    Environment = each.value.name
    Project     = local.project
  }
}
