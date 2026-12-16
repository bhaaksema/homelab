resource "talos_machine_secrets" "this" {}

resource "talos_image_factory_schematic" "raspi" {
  schematic = yamlencode({
    overlay = {
      image = "siderolabs/sbc-raspberrypi"
      name  = "rpi_generic"
    }
    customization = {
      systemExtensions = {
        officialExtensions = ["siderolabs/tailscale"]
      }
    }
  })
}

data "talos_image_factory_urls" "raspi" {
  talos_version = var.talos_version
  schematic_id  = talos_image_factory_schematic.raspi.id
  sbc           = "rpi_generic"
}

data "talos_machine_configuration" "controlplane" {
  cluster_name       = var.cluster_name
  cluster_endpoint   = var.cluster_endpoint
  machine_type       = "controlplane"
  machine_secrets    = talos_machine_secrets.this.machine_secrets
  kubernetes_version = var.kubernetes_version
  config_patches = [
    templatefile("patches/hostname.yaml.tmpl", { hostname = var.hostname }),
    file("patches/scheduling.yaml"),
    file("patches/tailscale.yaml"),
  ]
}

resource "talos_machine" "controlplane" {
  node                  = var.hostname
  client_configuration  = talos_machine_secrets.this.client_configuration
  machine_configuration = data.talos_machine_configuration.controlplane.machine_configuration
  image                 = data.talos_image_factory_urls.raspi.urls.installer

  drain_on_upgrade                = false
  ignore_kubernetes_upgrade_drift = true
}

data "dns_a_record_set" "node" {
  host = var.hostname
}

resource "talos_cluster" "this" {
  node                 = one(data.dns_a_record_set.node.addrs)
  endpoint             = talos_machine.controlplane.endpoint
  client_configuration = talos_machine_secrets.this.client_configuration
  kubernetes_version   = var.kubernetes_version
}

data "talos_client_configuration" "this" {
  cluster_name         = var.cluster_name
  client_configuration = talos_machine_secrets.this.client_configuration
  nodes                = [talos_machine.controlplane.node]
  endpoints            = [talos_machine.controlplane.endpoint]
}

resource "talos_cluster_kubeconfig" "this" {
  client_configuration = talos_machine_secrets.this.client_configuration
  node                 = talos_cluster.this.node
  endpoint             = talos_cluster.this.endpoint
}
