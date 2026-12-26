terraform {
  required_version = ">= 1.8"

  required_providers {
    dns = {
      source  = "hashicorp/dns"
      version = "~> 3.6"
    }
    talos = {
      source  = "siderolabs/talos"
      version = "~> 0.12.0"
    }
  }
}
