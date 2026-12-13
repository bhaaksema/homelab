variable "cluster_name" {
  description = "A name for the Talos cluster"
  type        = string
}

variable "cluster_endpoint" {
  description = "The endpoint for the Talos cluster"
  type        = string
}

variable "controlplane" {
  description = "The address for the Talos controlplane"
  type        = string
}
