variable "resource_group_name" {
  type = string
}

variable "build_preffix" {
  type = string
}

variable "custom_domain" {
  type = string
}

variable "cloudflare_zone_id" {
  type = string
}

variable "dmark_record" {
  sensitive = true
  type = string
  default = ""
}

variable "data_location" {
  type = string
}

 variable "smtp_test_email_resipient" {}