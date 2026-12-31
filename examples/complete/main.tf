# A production zone: strict TLS with HSTS, DNSSEC, a zone hold and every kind of record.
module "zone" {
  # Outside this repository:
  # source = "git::https://github.com/Think-Cube/terraform-cloudflare-zone.git?ref=v1.0.0"
  source = "../.."

  name       = "example.com"
  account_id = var.account_id

  plan = {
    rate_plan_id = "free"
  }

  # The secure defaults stay on; these settings are added to them or override them.
  settings = {
    ssl             = "strict"
    min_tls_version = "1.2"
    http3           = "on"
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

  dns_settings = {
    flatten_all_cnames = false
    ns_ttl             = 86400
    soa = {
      rname = "hostmaster.example.com"
    }
  }

  dnssec = {
    enabled = true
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
      comment = "Website"
    }
    apex_v6 = {
      name    = "@"
      type    = "AAAA"
      content = "2001:db8::10"
      proxied = true
    }
    www = {
      name    = "www"
      type    = "CNAME"
      content = "example.com"
      proxied = true
    }
    docs = {
      name    = "docs"
      type    = "CNAME"
      content = "example.github.io"
      tags    = ["service:docs"]
    }
    mx_primary = {
      name     = "@"
      type     = "MX"
      content  = "mx1.mail-provider.example"
      priority = 10
    }
    mx_backup = {
      name     = "@"
      type     = "MX"
      content  = "mx2.mail-provider.example"
      priority = 20
    }
    spf = {
      name    = "@"
      type    = "TXT"
      content = "v=spf1 include:mail-provider.example -all"
    }
    dmarc = {
      name    = "_dmarc"
      type    = "TXT"
      content = "v=DMARC1; p=reject; rua=mailto:dmarc@example.com"
    }
    caa_issue = {
      name = "@"
      type = "CAA"
      data = {
        flags = 0
        tag   = "issue"
        value = "letsencrypt.org"
      }
    }
    caa_iodef = {
      name = "@"
      type = "CAA"
      data = {
        flags = 0
        tag   = "iodef"
        value = "mailto:security@example.com"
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
