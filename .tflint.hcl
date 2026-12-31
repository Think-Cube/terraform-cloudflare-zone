# There is no TFLint ruleset for the Cloudflare provider, so only the Terraform language rules run.
plugin "terraform" {
  enabled = true
  preset  = "all"
}
