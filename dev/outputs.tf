output "kubeconfig" {
  value     = talos_cluster_kubeconfig.main.kubeconfig_raw
  sensitive = true
}

output "talosconfig" {
  value     = data.talos_client_configuration.main.talos_config
  sensitive = true
}
