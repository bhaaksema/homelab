resource "truenas_system_general" "main" {
  timezone = "Europe/Amsterdam"
}

resource "truenas_docker_config" "main" {
  pool = "flux"
}

locals {
  apps = {
    profilarr = {
      values = {
        profilarr = {
          additional_envs = [{
            name  = "ORIGIN"
            value = "https://profilarr.${var.cluster_name}"
          }]
        }
      }
    }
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
      values      = {}
    }, app)
  }

  name        = each.key
  catalog_app = each.value.catalog_app
  train       = "community"

  values = jsonencode(merge(each.value.values, {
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
  }))

  depends_on = [
    truenas_system_general.main,
    truenas_docker_config.main,
  ]
}
