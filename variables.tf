variable "cluster_endpoint" {
  type = string
}

variable "cluster_name" {
  type = string
}

variable "hostname" {
  type = string
}

variable "state_passphrase" {
  type      = string
  sensitive = true
}
