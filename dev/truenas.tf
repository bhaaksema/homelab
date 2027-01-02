resource "truenas_system_general" "main" {
  ui_port      = 81
  ui_httpsport = 444
  timezone     = "Europe/Amsterdam"
}

resource "truenas_docker_config" "main" {
  pool = "flux"
}

locals {
  apps = {
    prowlarr = {}
    radarr   = { media = true }
    sonarr   = { media = true }
    torrent  = { catalog_app = "qbittorrent", media = true }
  }
}

resource "truenas_app" "community" {
  for_each = {
    for name, app in local.apps : name => merge({
      catalog_app = name
      media       = false
    }, app)
  }

  name        = each.key
  catalog_app = each.value.catalog_app
  train       = "community"

  values = jsonencode({
    storage = {
      config = {
        type             = "host_path"
        host_path_config = { path = "/mnt/flux/apps/${each.value.catalog_app}" }
      }
      additional_storage = each.value.media ? [{
        type             = "host_path"
        mount_path       = "/media"
        host_path_config = { path = "/mnt/tank/media" }
      }] : []
    }
  })

  depends_on = [
    truenas_system_general.main,
    truenas_docker_config.main,
  ]
}

resource "truenas_app" "tailscale" {
  name        = "tailscale"
  catalog_app = "tailscale"
  train       = "community"

  values = jsonencode({
    tailscale = {
      advertise_exit_node = true
      advertise_routes    = ["10.0.0.0/8", "192.168.0.0/16"]
    }
    storage = {
      state = {
        type             = "host_path"
        host_path_config = { path = "/mnt/flux/apps/tailscale" }
      }
    }
  })

  depends_on = [
    truenas_system_general.main,
    truenas_docker_config.main,
  ]
}

resource "truenas_app" "profilarr" {
  name        = "profilarr"
  catalog_app = "profilarr"
  train       = "community"

  values = jsonencode({
    network = { web_port = { port_number = 6868 } }
    profilarr = {
      additional_envs = [{
        name  = "ORIGIN"
        value = "https://profilarr.${var.cluster_name}"
      }]
    }
    storage = {
      config = {
        type             = "host_path"
        host_path_config = { path = "/mnt/flux/apps/profilarr" }
      }
    }
  })

  depends_on = [
    truenas_system_general.main,
    truenas_docker_config.main,
  ]
}

resource "truenas_app" "speedtest" {
  name        = "speedtest"
  catalog_app = "open-speed-test"
  train       = "community"

  values = jsonencode({
    network = { http_port = { port_number = 3000 } }
  })

  depends_on = [
    truenas_system_general.main,
    truenas_docker_config.main,
  ]
}

resource "truenas_app" "traefik" {
  name       = "traefik"
  custom_app = true

  custom_compose_config_string = templatefile("compose/traefik.yaml", {
    domain       = var.cluster_name
    cf_api_token = var.cf_api_token
  })

  depends_on = [
    truenas_system_general.main,
    truenas_docker_config.main,
  ]
}

resource "truenas_app" "jellyfin" {
  name       = "jellyfin"
  custom_app = true

  custom_compose_config_string = templatefile("compose/jellyfin.yaml", {
    domain = var.cluster_name
  })

  depends_on = [
    truenas_system_general.main,
    truenas_docker_config.main,
  ]
}
