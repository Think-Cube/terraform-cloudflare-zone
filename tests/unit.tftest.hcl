mock_provider "cloudflare" {}

variables {
  name       = "example.com"
  account_id = "0123456789abcdef0123456789abcdef"
}

run "defaults" {
  command = plan

  assert {
    condition     = cloudflare_zone.this.name == "example.com" && cloudflare_zone.this.type == "full"
    error_message = "The zone must be a full zone with the given name."
  }

  assert {
    condition     = cloudflare_zone.this.account.id == var.account_id
    error_message = "The zone must belong to the given account."
  }

  assert {
    condition     = toset(keys(cloudflare_zone_setting.this)) == toset(["always_use_https", "automatic_https_rewrites", "min_tls_version", "tls_1_3"])
    error_message = "The secure defaults must manage exactly the four baseline settings."
  }

  assert {
    condition     = cloudflare_zone_setting.this["min_tls_version"].value == "1.2"
    error_message = "The baseline must set TLS 1.2 as the minimum."
  }

  assert {
    condition = (
      length(cloudflare_zone_subscription.this) == 0 && length(cloudflare_zone_dns_settings.this) == 0 &&
      length(cloudflare_zone_dnssec.this) == 0 && length(cloudflare_total_tls.this) == 0 &&
      length(cloudflare_zone_hold.this) == 0 && length(cloudflare_dns_record.this) == 0
    )
    error_message = "Optional features must stay unmanaged by default."
  }

  assert {
    condition     = output.dnssec == null
    error_message = "The dnssec output must be null when DNSSEC is not managed."
  }
}

run "no_secure_defaults" {
  command = plan

  variables {
    secure_defaults = false
  }

  assert {
    condition     = length(cloudflare_zone_setting.this) == 0
    error_message = "Without secure defaults and settings, no setting may be managed."
  }
}

run "settings_override_defaults" {
  command = plan

  variables {
    settings = {
      min_tls_version = "1.3"
      ssl             = "strict"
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
  }

  assert {
    condition     = cloudflare_zone_setting.this["min_tls_version"].value == "1.3"
    error_message = "A value in settings must take precedence over the secure defaults."
  }

  assert {
    condition     = cloudflare_zone_setting.this["ssl"].value == "strict"
    error_message = "Additional settings must be managed."
  }

  assert {
    condition     = cloudflare_zone_setting.this["security_header"].value.strict_transport_security.max_age == 31536000
    error_message = "Object-valued settings must be passed through unchanged."
  }

  assert {
    condition     = length(cloudflare_zone_setting.this) == 6
    error_message = "The four defaults and two new settings must be managed."
  }
}

run "complete" {
  command = plan

  variables {
    type                = "full"
    paused              = false
    vanity_name_servers = ["ns1.example.com", "ns2.example.com"]
    plan = {
      rate_plan_id = "pro"
      frequency    = "monthly"
    }
    dns_settings = {
      flatten_all_cnames  = false
      multi_provider      = false
      ns_ttl              = 86400
      secondary_overrides = false
      zone_mode           = "standard"
      nameservers = {
        type = "cloudflare.standard"
      }
      soa = {
        rname = "hostmaster.example.com"
        ttl   = 3600
      }
    }
    dnssec = {
      use_nsec3 = true
    }
    total_tls = {
      enabled               = true
      certificate_authority = "lets_encrypt"
    }
    hold = {
      include_subdomains = true
    }
    records = {
      apex = {
        name    = "@"
        type    = "A"
        content = "192.0.2.10"
        proxied = true
      }
      www = {
        name    = "www"
        type    = "CNAME"
        content = "example.com"
        proxied = true
        comment = "Website"
        tags    = ["env:prod"]
      }
      mail = {
        name     = "@"
        type     = "MX"
        content  = "mail.example.com"
        priority = 10
        ttl      = 3600
      }
      spf = {
        name    = "@"
        type    = "TXT"
        content = "v=spf1 -all"
      }
      caa = {
        name = "@"
        type = "CAA"
        data = {
          flags = 0
          tag   = "issue"
          value = "letsencrypt.org"
        }
      }
      sip = {
        name = "_sip._tcp"
        type = "SRV"
        data = {
          priority = 10
          weight   = 5
          port     = 5060
          target   = "sip.example.com"
        }
      }
    }
  }

  assert {
    condition     = cloudflare_zone_subscription.this[0].rate_plan.id == "pro" && cloudflare_zone_subscription.this[0].frequency == "monthly"
    error_message = "The subscription must use the given plan and frequency."
  }

  assert {
    condition     = cloudflare_zone_dns_settings.this[0].nameservers.type == "cloudflare.standard" && cloudflare_zone_dns_settings.this[0].soa.ttl == 3600
    error_message = "The DNS settings must be passed through."
  }

  assert {
    condition     = cloudflare_zone_dnssec.this[0].status == "active" && cloudflare_zone_dnssec.this[0].dnssec_use_nsec3 == true
    error_message = "DNSSEC must be active with NSEC3 when enabled defaults to true."
  }

  assert {
    condition     = cloudflare_total_tls.this[0].certificate_authority == "lets_encrypt"
    error_message = "Total TLS must use the given certificate authority."
  }

  assert {
    condition     = cloudflare_zone_hold.this[0].include_subdomains == true
    error_message = "The hold must include subdomains."
  }

  assert {
    condition     = length(cloudflare_dns_record.this) == 6
    error_message = "Every record must be created."
  }

  assert {
    condition     = cloudflare_dns_record.this["www"].proxied == true && cloudflare_dns_record.this["www"].ttl == 1
    error_message = "Proxied records must keep the automatic TTL."
  }

  assert {
    condition     = cloudflare_dns_record.this["mail"].priority == 10 && cloudflare_dns_record.this["mail"].ttl == 3600
    error_message = "MX records must keep their priority and TTL."
  }

  assert {
    condition     = cloudflare_dns_record.this["caa"].data.tag == "issue" && cloudflare_dns_record.this["sip"].data.port == 5060
    error_message = "Structured record data must be passed through."
  }

  assert {
    condition = (
      cloudflare_dns_record.this["apex"].name == "example.com" &&
      cloudflare_dns_record.this["www"].name == "www.example.com" &&
      cloudflare_dns_record.this["sip"].name == "_sip._tcp.example.com"
    )
    error_message = "@ and relative names must be expanded to fully qualified names."
  }
}

run "full_names_kept" {
  command = plan

  variables {
    records = {
      full = { name = "api.example.com", type = "A", content = "192.0.2.20" }
      apex = { name = "example.com", type = "TXT", content = "verification" }
    }
  }

  assert {
    condition     = cloudflare_dns_record.this["full"].name == "api.example.com" && cloudflare_dns_record.this["apex"].name == "example.com"
    error_message = "Names that are already fully qualified must not be changed."
  }
}

run "dnssec_disabled" {
  command = plan

  variables {
    dnssec = {
      enabled = false
    }
  }

  assert {
    condition     = cloudflare_zone_dnssec.this[0].status == "disabled"
    error_message = "enabled = false must turn DNSSEC off."
  }
}

run "invalid_name" {
  command = plan

  variables {
    name = "Example.COM."
  }

  expect_failures = [var.name]
}

run "invalid_account_id" {
  command = plan

  variables {
    account_id = "not-an-id"
  }

  expect_failures = [var.account_id]
}

run "invalid_record_type" {
  command = plan

  variables {
    records = {
      bad = { name = "x", type = "a", content = "192.0.2.1" }
    }
  }

  expect_failures = [var.records]
}

run "proxied_mx_rejected" {
  command = plan

  variables {
    records = {
      bad = { name = "@", type = "MX", content = "mail.example.com", priority = 10, proxied = true }
    }
  }

  expect_failures = [var.records]
}

run "proxied_needs_automatic_ttl" {
  command = plan

  variables {
    records = {
      bad = { name = "www", type = "A", content = "192.0.2.1", proxied = true, ttl = 300 }
    }
  }

  expect_failures = [var.records]
}

run "mx_needs_priority" {
  command = plan

  variables {
    records = {
      bad = { name = "@", type = "MX", content = "mail.example.com" }
    }
  }

  expect_failures = [var.records]
}

run "structured_type_needs_data" {
  command = plan

  variables {
    records = {
      bad = { name = "@", type = "CAA", content = "0 issue letsencrypt.org" }
    }
  }

  expect_failures = [var.records]
}

run "ttl_out_of_range" {
  command = plan

  variables {
    records = {
      bad = { name = "x", type = "A", content = "192.0.2.1", ttl = 10 }
    }
  }

  expect_failures = [var.records]
}

run "ssl_recommender_rejected" {
  command = plan

  variables {
    settings = { ssl_recommender = true }
  }

  expect_failures = [var.settings]
}

run "invalid_plan" {
  command = plan

  variables {
    plan = { rate_plan_id = "gold" }
  }

  expect_failures = [var.plan]
}
