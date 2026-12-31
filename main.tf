locals {
  # A baseline every plan supports; values from var.settings win.
  secure_settings = var.secure_defaults ? {
    always_use_https         = "on"
    automatic_https_rewrites = "on"
    min_tls_version          = "1.2"
    tls_1_3                  = "on"
  } : {}

  settings = merge(local.secure_settings, var.settings)

  # Cloudflare stores fully qualified names, so "@" and relative names are expanded here to keep the state stable.
  record_names = {
    for key, record in var.records : key => (
      record.name == "@" ? var.name :
      record.name == var.name || endswith(record.name, ".${var.name}") ? record.name :
      "${record.name}.${var.name}"
    )
  }
}

resource "cloudflare_zone" "this" {
  name                = var.name
  type                = var.type
  paused              = var.paused
  vanity_name_servers = var.vanity_name_servers

  account = {
    id = var.account_id
  }
}

resource "cloudflare_zone_subscription" "this" {
  count = var.plan == null ? 0 : 1

  zone_id   = cloudflare_zone.this.id
  frequency = var.plan.frequency

  rate_plan = {
    id = var.plan.rate_plan_id
  }
}

resource "cloudflare_zone_setting" "this" {
  # Setting values have different types, so the settings are an object rather than a map; iterate over the IDs.
  for_each = toset(keys(local.settings))

  zone_id    = cloudflare_zone.this.id
  setting_id = each.key
  value      = local.settings[each.key]

  # A plan change can make settings available, so they wait for the subscription.
  depends_on = [cloudflare_zone_subscription.this]
}

resource "cloudflare_zone_dns_settings" "this" {
  count = var.dns_settings == null ? 0 : 1

  zone_id             = cloudflare_zone.this.id
  flatten_all_cnames  = var.dns_settings.flatten_all_cnames
  multi_provider      = var.dns_settings.multi_provider
  ns_ttl              = var.dns_settings.ns_ttl
  secondary_overrides = var.dns_settings.secondary_overrides
  zone_mode           = var.dns_settings.zone_mode

  internal_dns = var.dns_settings.internal_dns_reference_zone_id == null ? null : {
    reference_zone_id = var.dns_settings.internal_dns_reference_zone_id
  }

  nameservers = var.dns_settings.nameservers
  soa         = var.dns_settings.soa
}

resource "cloudflare_zone_dnssec" "this" {
  count = var.dnssec == null ? 0 : 1

  zone_id             = cloudflare_zone.this.id
  status              = var.dnssec.enabled ? "active" : "disabled"
  dnssec_multi_signer = var.dnssec.multi_signer
  dnssec_presigned    = var.dnssec.presigned
  dnssec_use_nsec3    = var.dnssec.use_nsec3
}

resource "cloudflare_total_tls" "this" {
  count = var.total_tls == null ? 0 : 1

  zone_id               = cloudflare_zone.this.id
  enabled               = var.total_tls.enabled
  certificate_authority = var.total_tls.certificate_authority
}

resource "cloudflare_zone_hold" "this" {
  count = var.hold == null ? 0 : 1

  zone_id            = cloudflare_zone.this.id
  include_subdomains = var.hold.include_subdomains
  hold_after         = var.hold.hold_after
}

resource "cloudflare_dns_record" "this" {
  for_each = var.records

  zone_id                 = cloudflare_zone.this.id
  name                    = local.record_names[each.key]
  type                    = each.value.type
  content                 = each.value.content
  ttl                     = each.value.ttl
  proxied                 = each.value.proxied
  priority                = each.value.priority
  comment                 = each.value.comment
  tags                    = each.value.tags
  private_routing         = each.value.private_routing
  include_shadow_metadata = each.value.include_shadow_metadata
  settings                = each.value.settings
  data                    = each.value.data

  # Records depend on zone-wide DNS behaviour such as CNAME flattening.
  depends_on = [cloudflare_zone_dns_settings.this]
}
