# terraform-cloudflare-zone

[![CI](https://github.com/Think-Cube/terraform-cloudflare-zone/actions/workflows/module.yml/badge.svg)](https://github.com/Think-Cube/terraform-cloudflare-zone/actions/workflows/module.yml)
[![Release](https://img.shields.io/github/v/release/Think-Cube/terraform-cloudflare-zone)](https://github.com/Think-Cube/terraform-cloudflare-zone/releases)
[![License](https://img.shields.io/github/license/Think-Cube/terraform-cloudflare-zone)](LICENSE)

Terraform module for a Cloudflare zone: the zone and its plan, every zone setting, DNS settings, DNSSEC, Total TLS, a zone hold and DNS records of every type.

It works on every Cloudflare plan. The module manages only what you set, so settings and features that a plan does not offer are never touched.

## Usage

```hcl
module "zone" {
  source = "git::https://github.com/Think-Cube/terraform-cloudflare-zone.git?ref=v1.0.0"

  name       = "example.com"
  account_id = "0123456789abcdef0123456789abcdef"

  records = {
    www = {
      name    = "www"
      type    = "CNAME"
      content = "example.com"
      proxied = true
    }
  }
}
```

Pin `ref` to a release tag. Dependabot's `terraform` ecosystem proposes new releases of modules sourced this way.

The module does not configure the `cloudflare` provider; configure it in your root module, for example with an API token in `CLOUDFLARE_API_TOKEN`. The token needs `Zone:Edit`, `Zone Settings:Edit` and `DNS:Edit` on the zone, and `Zone:Edit` on the account to create zones.

For a full zone, set the `name_servers` output at the registrar. The zone stays `pending` until the registrar points at them.

### Security baseline

With `secure_defaults`, on by default, the zone redirects HTTP to HTTPS, rewrites insecure links, requires TLS 1.2 and enables TLS 1.3. These settings are available on every plan. Turn the baseline off, or override any of its values in `settings`.

The SSL mode is not part of the baseline, because `strict` needs a valid certificate on the origin. Set it in `settings` once the origin has one:

```hcl
  settings = {
    ssl = "strict"
    security_header = {
      strict_transport_security = {
        enabled            = true
        max_age            = 31536000
        include_subdomains = true
        preload            = true
        nosniff            = true
      }
    }
  }
```

### Settings

`settings` takes [zone setting IDs](https://developers.cloudflare.com/api/resources/zones/subresources/settings/) with values in the form the API expects: `"on"` or `"off"`, numbers, strings or objects. Removing a setting from `settings` stops managing it; Cloudflare keeps its last value, so set it explicitly to change it back.

### Records

`records` is a map with keys of your choice that stay stable, so that adding or removing one record never touches the others. Name records with `@` for the apex, relative to the zone such as `www`, or in full; the module sends the full name, which is how Cloudflare stores it. Use `content` for simple types and `data` for structured ones, such as CAA, SRV or TLSA. Proxied records use the automatic TTL.

### DNSSEC

After `dnssec = { enabled = true }`, publish the DS record from the `dnssec` output at the registrar. DNSSEC is not active until the registrar has it.

### Bring an existing zone under Terraform

Import the zone and its records with `import` blocks, as in the [existing-zone](examples/existing-zone) example, and run `terraform plan` until it shows the imports and no other changes. Keep `secure_defaults = false` until then, so that the first apply changes nothing.

### Not managed

- The SSL/TLS Recommender enrollment, which is not a regular setting.
- Rulesets, such as WAF, redirect, header and cache rules, which belong in [terraform-cloudflare-ruleset](https://github.com/Think-Cube/terraform-cloudflare-ruleset).
- Secondary DNS peers and TSIG keys, which are account-level resources shared between zones.

More in [examples](examples):

- [basic](examples/basic): a website with mail at another provider.
- [complete](examples/complete): strict TLS with HSTS, DNSSEC, a zone hold and many record types.
- [existing-zone](examples/existing-zone): importing a zone that was set up by hand.

## Development

The module is tested with `terraform test` against a mocked `cloudflare` provider, so no Cloudflare account is needed:

```bash
terraform fmt -recursive
terraform init -backend=false
terraform test
terraform-docs .
```

Pull requests also run TFLint, a Trivy misconfiguration scan and the tests on the oldest and newest supported Terraform and provider versions.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.14 |
| cloudflare | >= 5.27.0, < 6.0.0 |

## Providers

| Name | Version |
| ---- | ------- |
| cloudflare | >= 5.27.0, < 6.0.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [cloudflare_dns_record.this](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/resources/dns_record) | resource |
| [cloudflare_total_tls.this](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/resources/total_tls) | resource |
| [cloudflare_zone.this](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/resources/zone) | resource |
| [cloudflare_zone_dns_settings.this](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/resources/zone_dns_settings) | resource |
| [cloudflare_zone_dnssec.this](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/resources/zone_dnssec) | resource |
| [cloudflare_zone_hold.this](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/resources/zone_hold) | resource |
| [cloudflare_zone_setting.this](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/resources/zone_setting) | resource |
| [cloudflare_zone_subscription.this](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/resources/zone_subscription) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| account_id | ID of the Cloudflare account that owns the zone. Changing it creates a new zone. | `string` | n/a | yes |
| name | Domain name of the zone, such as `example.com`. Changing it creates a new zone. | `string` | n/a | yes |
| dns_settings | DNS settings of the zone; `null` leaves them unmanaged.<br/>- `flatten_all_cnames`: flatten every CNAME record, not only the one at the apex.<br/>- `multi_provider`: activate the zone even when other providers' name servers are listed at the registrar.<br/>- `ns_ttl`: TTL of the zone's NS records, in seconds.<br/>- `secondary_overrides`: allow proxied override records and apex CNAME flattening in a secondary zone.<br/>- `zone_mode`: `standard`, `cdn_only` or `dns_only`.<br/>- `internal_dns_reference_zone_id`: zone an internal zone falls back to.<br/>- `nameservers`: name server type (`cloudflare.standard`, `cloudflare.advanced`, `custom.account`, `custom.tenant` or `custom.zone`), with `ns_set` or `nameserver_set_id` for custom sets.<br/>- `soa`: SOA record values; omitted values stay as Cloudflare assigns them. | <pre>object({<br/>    flatten_all_cnames             = optional(bool)<br/>    multi_provider                 = optional(bool)<br/>    ns_ttl                         = optional(number)<br/>    secondary_overrides            = optional(bool)<br/>    zone_mode                      = optional(string)<br/>    internal_dns_reference_zone_id = optional(string)<br/>    nameservers = optional(object({<br/>      type              = string<br/>      ns_set            = optional(number)<br/>      nameserver_set_id = optional(string)<br/>    }))<br/>    soa = optional(object({<br/>      expire  = optional(number)<br/>      min_ttl = optional(number)<br/>      mname   = optional(string)<br/>      refresh = optional(number)<br/>      retry   = optional(number)<br/>      rname   = optional(string)<br/>      ttl     = optional(number)<br/>    }))<br/>  })</pre> | `null` | no |
| dnssec | DNSSEC for the zone; `null` leaves it unmanaged. After enabling it, publish the DS record from the `dnssec` output at the registrar.<br/>- `enabled`: sign the zone.<br/>- `multi_signer`: allow other providers to serve the signed zone as well.<br/>- `presigned`: transfer in a zone already signed by an external provider, for secondary zones.<br/>- `use_nsec3`: use NSEC3 instead of NSEC. | <pre>object({<br/>    enabled      = optional(bool, true)<br/>    multi_signer = optional(bool)<br/>    presigned    = optional(bool)<br/>    use_nsec3    = optional(bool)<br/>  })</pre> | `null` | no |
| hold | Zone hold, which stops anyone from adding this zone or its subdomains to another Cloudflare account; `null` leaves it unmanaged.<br/>- `include_subdomains`: extend the hold to subdomains and custom hostnames.<br/>- `hold_after`: future time in RFC 3339 format when a temporarily lifted hold comes back. | <pre>object({<br/>    include_subdomains = optional(bool)<br/>    hold_after         = optional(string)<br/>  })</pre> | `null` | no |
| paused | Use Cloudflare only for DNS, without proxying traffic through its network. `null` leaves the setting as Cloudflare has it. | `bool` | `null` | no |
| plan | Subscription of the zone; `null` leaves the plan unmanaged. Changing it changes what Cloudflare bills.<br/>- `rate_plan_id`: `free`, `lite`, `pro`, `pro_plus`, `business`, `enterprise` or a partner plan.<br/>- `frequency`: `weekly`, `monthly`, `quarterly` or `yearly`, where the plan supports it. | <pre>object({<br/>    rate_plan_id = string<br/>    frequency    = optional(string)<br/>  })</pre> | `null` | no |
| records | DNS records, keyed by any name that stays stable, so that adding or removing one record does not touch the others:<br/>- `name`: `@` for the apex, a name relative to the zone such as `www`, or the full name such as `www.example.com`. The module always sends the full name.<br/>- `type`: `A`, `AAAA`, `CNAME`, `MX`, `NS`, `OPENPGPKEY`, `PTR`, `TXT`, `CAA`, `CERT`, `DNSKEY`, `DS`, `HTTPS`, `LOC`, `NAPTR`, `SMIMEA`, `SRV`, `SSHFP`, `SVCB`, `TLSA` or `URI`.<br/>- `content`: value for simple types, such as an address, a hostname or a TXT string.<br/>- `data`: structured value for CAA, CERT, DNSKEY, DS, HTTPS, LOC, NAPTR, SMIMEA, SRV, SSHFP, SVCB, TLSA and URI records.<br/>- `ttl`: seconds, or `1` for automatic, which proxied records use. Defaults to `1`.<br/>- `proxied`: send traffic through Cloudflare, for A, AAAA and CNAME records.<br/>- `priority`: for MX, SRV and URI records.<br/>- `comment`, `tags`: notes that do not affect DNS answers.<br/>- `settings`: `flatten_cname`, `ipv4_only` and `ipv6_only`.<br/>- `private_routing`: route to the origin over a private network.<br/>- `include_shadow_metadata`: include shadowed-record information in the API response. | <pre>map(object({<br/>    name                    = string<br/>    type                    = string<br/>    content                 = optional(string)<br/>    ttl                     = optional(number, 1)<br/>    proxied                 = optional(bool)<br/>    priority                = optional(number)<br/>    comment                 = optional(string)<br/>    tags                    = optional(set(string))<br/>    private_routing         = optional(bool)<br/>    include_shadow_metadata = optional(bool)<br/>    settings = optional(object({<br/>      flatten_cname = optional(bool)<br/>      ipv4_only     = optional(bool)<br/>      ipv6_only     = optional(bool)<br/>    }))<br/>    data = optional(object({<br/>      algorithm      = optional(number)<br/>      altitude       = optional(number)<br/>      certificate    = optional(string)<br/>      digest         = optional(string)<br/>      digest_type    = optional(number)<br/>      fingerprint    = optional(string)<br/>      flags          = optional(any)<br/>      key_tag        = optional(number)<br/>      lat_degrees    = optional(number)<br/>      lat_direction  = optional(string)<br/>      lat_minutes    = optional(number)<br/>      lat_seconds    = optional(number)<br/>      long_degrees   = optional(number)<br/>      long_direction = optional(string)<br/>      long_minutes   = optional(number)<br/>      long_seconds   = optional(number)<br/>      matching_type  = optional(number)<br/>      order          = optional(number)<br/>      port           = optional(number)<br/>      precision_horz = optional(number)<br/>      precision_vert = optional(number)<br/>      preference     = optional(number)<br/>      priority       = optional(number)<br/>      protocol       = optional(number)<br/>      public_key     = optional(string)<br/>      regex          = optional(string)<br/>      replacement    = optional(string)<br/>      selector       = optional(number)<br/>      service        = optional(string)<br/>      size           = optional(number)<br/>      tag            = optional(string)<br/>      target         = optional(string)<br/>      type           = optional(number)<br/>      usage          = optional(number)<br/>      value          = optional(string)<br/>      weight         = optional(number)<br/>    }))<br/>  }))</pre> | `{}` | no |
| secure_defaults | Apply a security baseline that works on every plan: HTTPS only, automatic HTTPS rewrites, TLS 1.2 as the minimum and TLS 1.3 on. Values in `settings` take precedence. | `bool` | `true` | no |
| settings | Zone settings by setting ID, with values in the form the Cloudflare API expects, such as `{ ssl = "strict", min_tls_version = "1.2", always_use_https = "on", security_header = { strict_transport_security = { enabled = true, max_age = 31536000, include_subdomains = true, preload = true, nosniff = true } } }`.<br/>Only the settings listed here and in `secure_defaults` are managed, so settings that a plan does not offer are never touched. See https://developers.cloudflare.com/api/resources/zones/subresources/settings/ for the setting IDs.<br/>Removing a setting stops managing it; Cloudflare keeps its last value. | `any` | `{}` | no |
| total_tls | Total TLS, which issues a certificate for every proxied hostname, on Advanced Certificate Manager; `null` leaves it unmanaged.<br/>- `enabled`: order certificates for proxied hostnames.<br/>- `certificate_authority`: `google`, `lets_encrypt` or `ssl_com`. | <pre>object({<br/>    enabled               = bool<br/>    certificate_authority = optional(string)<br/>  })</pre> | `null` | no |
| type | Zone type: `full` when Cloudflare is the authoritative DNS, `partial` for a CNAME setup on Business and Enterprise plans, `secondary` when Cloudflare transfers the zone from another primary, or `internal`. | `string` | `"full"` | no |
| vanity_name_servers | Custom names for the zone's name servers, such as `ns1.example.com`, on Business and Enterprise plans. | `list(string)` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| dnssec | DS record and its parts to publish at the registrar once DNSSEC is enabled, or `null` when the module does not manage DNSSEC. |
| id | ID of the zone, for the zone_id argument of other Cloudflare resources. |
| name | Domain name of the zone. |
| name_servers | Cloudflare name servers assigned to the zone, to set at the registrar for a full zone. |
| record_ids | IDs of the DNS records, by the keys of `records`. |
| records | The whole `cloudflare_dns_record` resources, by the keys of `records`, for attributes without a dedicated output. |
| resource | Attributes of the `cloudflare_zone` resource without a dedicated output. The deprecated `permissions` and `plan` attributes are left out, so that using this output raises no deprecation warnings. |
| status | Status of the zone: `initializing`, `pending`, `active` or `moved`. A full zone stays `pending` until the registrar points at `name_servers`. |
| verification_key | Key to publish as a TXT record at the current DNS provider to verify a partial zone. |
<!-- END_TF_DOCS -->

## License

This project is licensed under the [MIT License](LICENSE).
