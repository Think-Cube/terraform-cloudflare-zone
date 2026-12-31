# Bring a zone that was set up by hand under Terraform without recreating anything.
# Run terraform plan first: it must show the imports and no changes to the existing values.
import {
  to = module.zone.cloudflare_zone.this
  id = var.zone_id
}

import {
  to = module.zone.cloudflare_dns_record.this["www"]
  id = "${var.zone_id}/${var.www_record_id}"
}

module "zone" {
  # Outside this repository:
  # source = "git::https://github.com/Think-Cube/terraform-cloudflare-zone.git?ref=v1.0.0"
  source = "../.."

  name       = "example.com"
  account_id = var.account_id

  # Leave the existing settings as they are until the import is done.
  secure_defaults = false

  records = {
    www = {
      name    = "www.example.com"
      type    = "CNAME"
      content = "example.com"
      proxied = true
    }
  }
}
