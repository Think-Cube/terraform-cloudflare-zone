variable "account_id" {
  description = "ID of the Cloudflare account."
  type        = string
}

variable "zone_id" {
  description = "ID of the zone that already exists in Cloudflare."
  type        = string
}

variable "www_record_id" {
  description = "ID of the existing www record, from the Cloudflare dashboard or API."
  type        = string
}
