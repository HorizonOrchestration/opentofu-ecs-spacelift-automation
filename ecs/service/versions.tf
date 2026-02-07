terraform {
  required_version = ">= 1.10.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
  }
}

locals {
  # Filter containers that have essential != false (i.e., essential containers)
  backend_containers = {
    for container in var.container_definitions : container.name => container
    if lookup(container, "essential", true) != false
  }
}
