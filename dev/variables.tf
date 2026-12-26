variable "cluster_name" {
  type = string
}

variable "passphrase" {
  type      = string
  sensitive = true
}
