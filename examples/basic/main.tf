# A website with mail at another provider: the secure defaults, a proxied site and the mail records.
module "zone" {
  # Outside this repository:
  # source = "git::https://github.com/Think-Cube/terraform-cloudflare-zone.git?ref=v1.0.0"
  source = "../.."

  name       = "example.com"
  account_id = var.account_id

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
    }
    mx = {
      name     = "@"
      type     = "MX"
      content  = "mx.mail-provider.example"
      priority = 10
    }
    spf = {
      name    = "@"
      type    = "TXT"
      content = "v=spf1 include:mail-provider.example -all"
    }
  }
}
