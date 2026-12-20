resource "talos_machine_secrets" "main" {}

resource "talos_image_factory_schematic" "rpi" {
  schematic = file("schematics/rpi.yaml")
}

data "talos_image_factory_urls" "rpi" {
  talos_version = "v1.14.8"
  schematic_id  = talos_image_factory_schematic.rpi.id
  sbc           = "rpi_generic"
}

data "talos_machine_configuration" "controlplane" {
  cluster_name       = var.cluster_name
  cluster_endpoint   = var.cluster_endpoint
  machine_type       = "controlplane"
  machine_secrets    = talos_machine_secrets.main.machine_secrets
  kubernetes_version = "v1.37.0"
  config_patches = [
    templatefile("patches/hostname.yaml.tmpl", { hostname = var.hostname }),
    file("patches/openspeedtest.yaml"),
    file("patches/scheduling.yaml"),
    file("patches/tailscale.yaml"),
  ]
}

resource "talos_machine" "controlplane" {
  node                  = var.hostname
  client_configuration  = talos_machine_secrets.main.client_configuration
  machine_configuration = data.talos_machine_configuration.controlplane.machine_configuration
  image                 = data.talos_image_factory_urls.rpi.urls.installer

  drain_on_upgrade                = false
  ignore_kubernetes_upgrade_drift = true
}

data "dns_a_record_set" "node" {
  host = var.hostname
}

resource "talos_cluster" "main" {
  node                 = one(data.dns_a_record_set.node.addrs)
  endpoint             = talos_machine.controlplane.endpoint
  client_configuration = talos_machine_secrets.main.client_configuration
  kubernetes_version   = data.talos_machine_configuration.controlplane.kubernetes_version
}

data "talos_client_configuration" "main" {
  cluster_name         = var.cluster_name
  client_configuration = talos_machine_secrets.main.client_configuration
  nodes                = [talos_machine.controlplane.node]
  endpoints            = [talos_machine.controlplane.endpoint]
}

resource "talos_cluster_kubeconfig" "main" {
  client_configuration = talos_machine_secrets.main.client_configuration
  node                 = talos_cluster.main.node
  endpoint             = talos_cluster.main.endpoint
}
