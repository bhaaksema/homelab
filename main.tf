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
  cluster_name     = var.cluster_name
  cluster_endpoint = var.cluster_endpoint
  machine_type     = "controlplane"
  machine_secrets  = talos_machine_secrets.this.machine_secrets
  config_patches = [
    templatefile("patches/hostname.yaml.tmpl", { hostname = var.hostname }),
    file("patches/tailscale.yaml"),
  ]
}

resource "talos_machine" "controlplane" {
  client_configuration  = talos_machine_secrets.this.client_configuration
  machine_configuration = data.talos_machine_configuration.controlplane.machine_configuration
  node                  = var.hostname
  image                 = data.talos_image_factory_urls.raspi.urls.installer
  drain_on_upgrade      = false
}

data "talos_client_configuration" "this" {
  cluster_name         = var.cluster_name
  client_configuration = talos_machine_secrets.this.client_configuration
  endpoints            = [var.hostname]
}

resource "talos_cluster_kubeconfig" "this" {
  client_configuration = talos_machine_secrets.this.client_configuration
  node                 = var.hostname
}
