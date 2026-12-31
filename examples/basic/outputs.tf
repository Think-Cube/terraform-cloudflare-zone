output "name_servers" {
  description = "Name servers to set at the registrar."
  value       = module.zone.name_servers
}
