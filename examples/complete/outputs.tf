output "name_servers" {
  description = "Name servers to set at the registrar."
  value       = module.zone.name_servers
}

output "ds_record" {
  description = "DS record to publish at the registrar."
  value       = module.zone.dnssec.ds
}
