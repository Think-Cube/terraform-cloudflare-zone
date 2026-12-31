variable "name" {
  description = "Domain name of the zone, such as `example.com`. Changing it creates a new zone."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\\.)+[a-z0-9-]{2,63}$", var.name))
    error_message = "name must be a lowercase domain name in Punycode, such as example.com, without a trailing dot."
  }
}

variable "account_id" {
  description = "ID of the Cloudflare account that owns the zone. Changing it creates a new zone."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[0-9a-f]{32}$", var.account_id))
    error_message = "account_id must be a 32-character Cloudflare account ID."
  }
}

variable "type" {
  description = "Zone type: `full` when Cloudflare is the authoritative DNS, `partial` for a CNAME setup on Business and Enterprise plans, `secondary` when Cloudflare transfers the zone from another primary, or `internal`."
  type        = string
  default     = "full"
  nullable    = false

  validation {
    condition     = contains(["full", "partial", "secondary", "internal"], var.type)
    error_message = "type must be full, partial, secondary or internal."
  }
}

variable "paused" {
  description = "Use Cloudflare only for DNS, without proxying traffic through its network. `null` leaves the setting as Cloudflare has it."
  type        = bool
  default     = null
}

variable "vanity_name_servers" {
  description = "Custom names for the zone's name servers, such as `ns1.example.com`, on Business and Enterprise plans."
  type        = list(string)
  default     = null
}

variable "plan" {
  description = <<-EOT
    Subscription of the zone; `null` leaves the plan unmanaged. Changing it changes what Cloudflare bills.
    - `rate_plan_id`: `free`, `lite`, `pro`, `pro_plus`, `business`, `enterprise` or a partner plan.
    - `frequency`: `weekly`, `monthly`, `quarterly` or `yearly`, where the plan supports it.
  EOT
  type = object({
    rate_plan_id = string
    frequency    = optional(string)
  })
  default = null

  validation {
    condition = var.plan == null || contains([
      "free", "lite", "pro", "pro_plus", "business", "enterprise",
      "partners_free", "partners_pro", "partners_business", "partners_enterprise", "partners_ent",
    ], try(var.plan.rate_plan_id, ""))
    error_message = "plan.rate_plan_id must be one of the plans Cloudflare lists, such as free, pro, business or enterprise."
  }

  validation {
    condition     = try(var.plan.frequency, null) == null || contains(["weekly", "monthly", "quarterly", "yearly"], try(var.plan.frequency, ""))
    error_message = "plan.frequency must be weekly, monthly, quarterly or yearly."
  }
}

variable "secure_defaults" {
  description = "Apply a security baseline that works on every plan: HTTPS only, automatic HTTPS rewrites, TLS 1.2 as the minimum and TLS 1.3 on. Values in `settings` take precedence."
  type        = bool
  default     = true
  nullable    = false
}

variable "settings" {
  description = <<-EOT
    Zone settings by setting ID, with values in the form the Cloudflare API expects, such as `{ ssl = "strict", min_tls_version = "1.2", always_use_https = "on", security_header = { strict_transport_security = { enabled = true, max_age = 31536000, include_subdomains = true, preload = true, nosniff = true } } }`.
    Only the settings listed here and in `secure_defaults` are managed, so settings that a plan does not offer are never touched. See https://developers.cloudflare.com/api/resources/zones/subresources/settings/ for the setting IDs.
    Removing a setting stops managing it; Cloudflare keeps its last value.
  EOT
  type        = any
  default     = {}
  nullable    = false

  validation {
    condition     = can(keys(var.settings))
    error_message = "settings must be a map of setting IDs to values."
  }

  validation {
    condition     = !contains(keys(var.settings), "ssl_recommender")
    error_message = "The ssl_recommender enrollment is not a regular setting and is not managed by this module."
  }
}

variable "dns_settings" {
  description = <<-EOT
    DNS settings of the zone; `null` leaves them unmanaged.
    - `flatten_all_cnames`: flatten every CNAME record, not only the one at the apex.
    - `multi_provider`: activate the zone even when other providers' name servers are listed at the registrar.
    - `ns_ttl`: TTL of the zone's NS records, in seconds.
    - `secondary_overrides`: allow proxied override records and apex CNAME flattening in a secondary zone.
    - `zone_mode`: `standard`, `cdn_only` or `dns_only`.
    - `internal_dns_reference_zone_id`: zone an internal zone falls back to.
    - `nameservers`: name server type (`cloudflare.standard`, `cloudflare.advanced`, `custom.account`, `custom.tenant` or `custom.zone`), with `ns_set` or `nameserver_set_id` for custom sets.
    - `soa`: SOA record values; omitted values stay as Cloudflare assigns them.
  EOT
  type = object({
    flatten_all_cnames             = optional(bool)
    multi_provider                 = optional(bool)
    ns_ttl                         = optional(number)
    secondary_overrides            = optional(bool)
    zone_mode                      = optional(string)
    internal_dns_reference_zone_id = optional(string)
    nameservers = optional(object({
      type              = string
      ns_set            = optional(number)
      nameserver_set_id = optional(string)
    }))
    soa = optional(object({
      expire  = optional(number)
      min_ttl = optional(number)
      mname   = optional(string)
      refresh = optional(number)
      retry   = optional(number)
      rname   = optional(string)
      ttl     = optional(number)
    }))
  })
  default = null

  validation {
    condition     = try(var.dns_settings.zone_mode, null) == null || contains(["standard", "cdn_only", "dns_only"], try(var.dns_settings.zone_mode, ""))
    error_message = "dns_settings.zone_mode must be standard, cdn_only or dns_only."
  }

  validation {
    condition = try(var.dns_settings.nameservers, null) == null || contains(
      ["cloudflare.standard", "cloudflare.advanced", "custom.account", "custom.tenant", "custom.zone"],
      try(var.dns_settings.nameservers.type, "")
    )
    error_message = "dns_settings.nameservers.type must be cloudflare.standard, cloudflare.advanced, custom.account, custom.tenant or custom.zone."
  }
}

variable "dnssec" {
  description = <<-EOT
    DNSSEC for the zone; `null` leaves it unmanaged. After enabling it, publish the DS record from the `dnssec` output at the registrar.
    - `enabled`: sign the zone.
    - `multi_signer`: allow other providers to serve the signed zone as well.
    - `presigned`: transfer in a zone already signed by an external provider, for secondary zones.
    - `use_nsec3`: use NSEC3 instead of NSEC.
  EOT
  type = object({
    enabled      = optional(bool, true)
    multi_signer = optional(bool)
    presigned    = optional(bool)
    use_nsec3    = optional(bool)
  })
  default = null
}

variable "total_tls" {
  description = <<-EOT
    Total TLS, which issues a certificate for every proxied hostname, on Advanced Certificate Manager; `null` leaves it unmanaged.
    - `enabled`: order certificates for proxied hostnames.
    - `certificate_authority`: `google`, `lets_encrypt` or `ssl_com`.
  EOT
  type = object({
    enabled               = bool
    certificate_authority = optional(string)
  })
  default = null

  validation {
    condition     = try(var.total_tls.certificate_authority, null) == null || contains(["google", "lets_encrypt", "ssl_com"], try(var.total_tls.certificate_authority, ""))
    error_message = "total_tls.certificate_authority must be google, lets_encrypt or ssl_com."
  }
}

variable "hold" {
  description = <<-EOT
    Zone hold, which stops anyone from adding this zone or its subdomains to another Cloudflare account; `null` leaves it unmanaged.
    - `include_subdomains`: extend the hold to subdomains and custom hostnames.
    - `hold_after`: future time in RFC 3339 format when a temporarily lifted hold comes back.
  EOT
  type = object({
    include_subdomains = optional(bool)
    hold_after         = optional(string)
  })
  default = null
}

variable "records" {
  description = <<-EOT
    DNS records, keyed by any name that stays stable, so that adding or removing one record does not touch the others:
    - `name`: `@` for the apex, a name relative to the zone such as `www`, or the full name such as `www.example.com`. The module always sends the full name.
    - `type`: `A`, `AAAA`, `CNAME`, `MX`, `NS`, `OPENPGPKEY`, `PTR`, `TXT`, `CAA`, `CERT`, `DNSKEY`, `DS`, `HTTPS`, `LOC`, `NAPTR`, `SMIMEA`, `SRV`, `SSHFP`, `SVCB`, `TLSA` or `URI`.
    - `content`: value for simple types, such as an address, a hostname or a TXT string.
    - `data`: structured value for CAA, CERT, DNSKEY, DS, HTTPS, LOC, NAPTR, SMIMEA, SRV, SSHFP, SVCB, TLSA and URI records.
    - `ttl`: seconds, or `1` for automatic, which proxied records use. Defaults to `1`.
    - `proxied`: send traffic through Cloudflare, for A, AAAA and CNAME records.
    - `priority`: for MX, SRV and URI records.
    - `comment`, `tags`: notes that do not affect DNS answers.
    - `settings`: `flatten_cname`, `ipv4_only` and `ipv6_only`.
    - `private_routing`: route to the origin over a private network.
    - `include_shadow_metadata`: include shadowed-record information in the API response.
  EOT
  type = map(object({
    name                    = string
    type                    = string
    content                 = optional(string)
    ttl                     = optional(number, 1)
    proxied                 = optional(bool)
    priority                = optional(number)
    comment                 = optional(string)
    tags                    = optional(set(string))
    private_routing         = optional(bool)
    include_shadow_metadata = optional(bool)
    settings = optional(object({
      flatten_cname = optional(bool)
      ipv4_only     = optional(bool)
      ipv6_only     = optional(bool)
    }))
    data = optional(object({
      algorithm      = optional(number)
      altitude       = optional(number)
      certificate    = optional(string)
      digest         = optional(string)
      digest_type    = optional(number)
      fingerprint    = optional(string)
      flags          = optional(any)
      key_tag        = optional(number)
      lat_degrees    = optional(number)
      lat_direction  = optional(string)
      lat_minutes    = optional(number)
      lat_seconds    = optional(number)
      long_degrees   = optional(number)
      long_direction = optional(string)
      long_minutes   = optional(number)
      long_seconds   = optional(number)
      matching_type  = optional(number)
      order          = optional(number)
      port           = optional(number)
      precision_horz = optional(number)
      precision_vert = optional(number)
      preference     = optional(number)
      priority       = optional(number)
      protocol       = optional(number)
      public_key     = optional(string)
      regex          = optional(string)
      replacement    = optional(string)
      selector       = optional(number)
      service        = optional(string)
      size           = optional(number)
      tag            = optional(string)
      target         = optional(string)
      type           = optional(number)
      usage          = optional(number)
      value          = optional(string)
      weight         = optional(number)
    }))
  }))
  default  = {}
  nullable = false

  validation {
    condition = alltrue([for record in values(var.records) : contains([
      "A", "AAAA", "CNAME", "MX", "NS", "OPENPGPKEY", "PTR", "TXT", "CAA", "CERT", "DNSKEY",
      "DS", "HTTPS", "LOC", "NAPTR", "SMIMEA", "SRV", "SSHFP", "SVCB", "TLSA", "URI",
    ], record.type)])
    error_message = "Every record type must be one of the types Cloudflare supports, such as A, AAAA, CNAME, MX, TXT, CAA or SRV, in upper case."
  }

  validation {
    condition     = alltrue([for record in values(var.records) : record.ttl == 1 || (record.ttl >= 30 && record.ttl <= 86400)])
    error_message = "Every record ttl must be 1 for automatic, or between 30 and 86400 seconds; values below 60 need an Enterprise zone."
  }

  validation {
    condition     = alltrue([for record in values(var.records) : record.proxied != true || contains(["A", "AAAA", "CNAME"], record.type)])
    error_message = "Only A, AAAA and CNAME records can be proxied."
  }

  validation {
    condition     = alltrue([for record in values(var.records) : record.proxied != true || record.ttl == 1])
    error_message = "Proxied records must use ttl = 1 (automatic)."
  }

  validation {
    condition     = alltrue([for record in values(var.records) : record.type != "MX" || record.priority != null])
    error_message = "MX records need a priority."
  }

  validation {
    condition = alltrue([for record in values(var.records) : (
      contains(["CAA", "CERT", "DNSKEY", "DS", "HTTPS", "LOC", "NAPTR", "SMIMEA", "SRV", "SSHFP", "SVCB", "TLSA", "URI"], record.type)
      ? record.data != null
      : record.content != null
    )])
    error_message = "Records of type CAA, CERT, DNSKEY, DS, HTTPS, LOC, NAPTR, SMIMEA, SRV, SSHFP, SVCB, TLSA and URI need data; every other type needs content."
  }
}
