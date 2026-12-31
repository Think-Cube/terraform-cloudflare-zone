output "id" {
  description = "ID of the zone, for the zone_id argument of other Cloudflare resources."
  value       = cloudflare_zone.this.id
}

output "name" {
  description = "Domain name of the zone."
  value       = cloudflare_zone.this.name
}

output "name_servers" {
  description = "Cloudflare name servers assigned to the zone, to set at the registrar for a full zone."
  value       = cloudflare_zone.this.name_servers
}

output "status" {
  description = "Status of the zone: `initializing`, `pending`, `active` or `moved`. A full zone stays `pending` until the registrar points at `name_servers`."
  value       = cloudflare_zone.this.status
}

output "verification_key" {
  description = "Key to publish as a TXT record at the current DNS provider to verify a partial zone."
  value       = cloudflare_zone.this.verification_key
}

output "dnssec" {
  description = "DS record and its parts to publish at the registrar once DNSSEC is enabled, or `null` when the module does not manage DNSSEC."
  value = var.dnssec == null ? null : {
    status      = cloudflare_zone_dnssec.this[0].status
    ds          = cloudflare_zone_dnssec.this[0].ds
    key_tag     = cloudflare_zone_dnssec.this[0].key_tag
    algorithm   = cloudflare_zone_dnssec.this[0].algorithm
    digest_type = cloudflare_zone_dnssec.this[0].digest_type
    digest      = cloudflare_zone_dnssec.this[0].digest
    flags       = cloudflare_zone_dnssec.this[0].flags
    public_key  = cloudflare_zone_dnssec.this[0].public_key
  }
}

output "record_ids" {
  description = "IDs of the DNS records, by the keys of `records`."
  value       = { for key, record in cloudflare_dns_record.this : key => record.id }
}

output "records" {
  description = "The whole `cloudflare_dns_record` resources, by the keys of `records`, for attributes without a dedicated output."
  value       = cloudflare_dns_record.this
}

output "resource" {
  description = "Attributes of the `cloudflare_zone` resource without a dedicated output. The deprecated `permissions` and `plan` attributes are left out, so that using this output raises no deprecation warnings."
  value = {
    id                    = cloudflare_zone.this.id
    name                  = cloudflare_zone.this.name
    type                  = cloudflare_zone.this.type
    status                = cloudflare_zone.this.status
    paused                = cloudflare_zone.this.paused
    account               = cloudflare_zone.this.account
    name_servers          = cloudflare_zone.this.name_servers
    vanity_name_servers   = cloudflare_zone.this.vanity_name_servers
    original_name_servers = cloudflare_zone.this.original_name_servers
    original_registrar    = cloudflare_zone.this.original_registrar
    original_dnshost      = cloudflare_zone.this.original_dnshost
    verification_key      = cloudflare_zone.this.verification_key
    cname_suffix          = cloudflare_zone.this.cname_suffix
    development_mode      = cloudflare_zone.this.development_mode
    meta                  = cloudflare_zone.this.meta
    owner                 = cloudflare_zone.this.owner
    tenant                = cloudflare_zone.this.tenant
    tenant_unit           = cloudflare_zone.this.tenant_unit
    activated_on          = cloudflare_zone.this.activated_on
    created_on            = cloudflare_zone.this.created_on
    modified_on           = cloudflare_zone.this.modified_on
  }
}
