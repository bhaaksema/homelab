resource "truenas_system_general" "main" {
  timezone = "Europe/Amsterdam"
}

resource "truenas_docker_config" "main" {
  pool = "flux"
}

resource "truenas_app" "community" {
  for_each = {
    prowlarr = { media = false }
    radarr   = { media = true }
    sonarr   = { media = true }
  }

  name        = each.key
  catalog_app = each.key
  train       = "community"

  values = jsonencode({
    storage = {
      config = {
        type             = "host_path"
        host_path_config = { path = "/mnt/flux/apps/${each.key}" }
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
