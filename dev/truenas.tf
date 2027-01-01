resource "truenas_system_general" "main" {
  timezone = "Europe/Amsterdam"
}

resource "truenas_docker_config" "main" {
  pool = "flux"
}
