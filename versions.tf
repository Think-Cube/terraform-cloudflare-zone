terraform {
  required_version = ">= 1.14"

  required_providers {
    cloudflare = {
      source = "cloudflare/cloudflare"
      # 5.27.0 is the oldest release with the current schemas of the zone, DNS settings and DNS record resources.
      version = ">= 5.27.0, < 6.0.0"
    }
  }
}
