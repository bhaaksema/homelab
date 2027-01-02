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
    truenas = {
      source  = "truenas/truenas"
      version = "~> 1.12"
    }
  }

  encryption {
    key_provider "pbkdf2" "main" {
      passphrase = var.passphrase
    }

    method "aes_gcm" "main" {
      keys = key_provider.pbkdf2.main
    }

    state {
      method = method.aes_gcm.main
    }
  }
}

provider "truenas" {
  endpoint = "wss://truenas.${var.cluster_name}:444/api/current"
  api_key  = var.tn_api_key
  username = "truenas_admin"
  insecure = true
}
