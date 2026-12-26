locals {
  node = "rpi.${var.cluster_name}.ts.net"
}

data "dns_a_record_set" "node" {
  host = local.node
}

resource "talos_machine_secrets" "main" {}

data "talos_machine_configuration" "controlplane" {
  cluster_endpoint = "https://${local.node}:6443"
  cluster_name     = var.cluster_name
  machine_secrets  = talos_machine_secrets.main.machine_secrets
  machine_type     = "controlplane"

  config_patches = [
    templatefile("patches/hostname.yaml.tmpl", { hostname = local.node }),
    file("patches/flux.yaml"),
    file("patches/openspeedtest.yaml"),
    file("patches/scheduling.yaml"),
    file("patches/tailscale.yaml"),
  ]
}

resource "talos_image_factory_schematic" "rpi" {
  schematic = file("schematics/rpi.yaml")
}

data "talos_image_factory_versions" "main" {
  filters = { stable_versions_only = true }
}

data "talos_image_factory_urls" "rpi" {
  schematic_id = talos_image_factory_schematic.rpi.id
  sbc          = "rpi_generic"

  talos_version = element([
    for version in data.talos_image_factory_versions.main.talos_versions : version
    if startswith(version, data.talos_machine_configuration.controlplane.talos_version)
  ], -1)
}

resource "talos_machine" "controlplane" {
  client_configuration  = talos_machine_secrets.main.client_configuration
  machine_configuration = data.talos_machine_configuration.controlplane.machine_configuration
  node                  = local.node
  image                 = data.talos_image_factory_urls.rpi.urls.installer

  drain_on_upgrade                = false
  ignore_kubernetes_upgrade_drift = true
}

resource "talos_cluster" "main" {
  client_configuration = talos_machine_secrets.main.client_configuration
  kubernetes_version   = data.talos_machine_configuration.controlplane.kubernetes_version
  node                 = one(data.dns_a_record_set.node.addrs)
  endpoint             = talos_machine.controlplane.endpoint
}

data "talos_client_configuration" "main" {
  client_configuration = talos_machine_secrets.main.client_configuration
  cluster_name         = var.cluster_name
  endpoints            = [talos_machine.controlplane.endpoint]
  nodes                = [talos_machine.controlplane.node]
}

resource "talos_cluster_kubeconfig" "main" {
  client_configuration = talos_machine_secrets.main.client_configuration
  node                 = talos_cluster.main.node
  endpoint             = talos_cluster.main.endpoint
}
