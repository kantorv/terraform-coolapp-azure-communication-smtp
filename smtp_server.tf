resource "azurerm_email_communication_service" "example" {
  name                = "subappsmtp-email-communication-service-${var.build_preffix}"
  resource_group_name =  var.resource_group_name
  data_location       = var.data_location
  # https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/communication_service#data_location-1

  #   communication_service_name = "subappv3-smtp-communication-service-${var.env}${var.run_id}"
  #   email_communication_service_name = "subappv3-smtp-email-communication-service-${var.env}${var.run_id}"
  #   communication_service_data_location = var.communication_service_data_location
}

resource "azapi_resource" "custom_domain" {

  type      = "Microsoft.Communication/emailServices/domains@2023-04-01"
  name      = var.custom_domain
  location  = "global"
  parent_id = azurerm_email_communication_service.example.id

  body = {
    properties = {
      domainManagement       = "CustomerManaged"
      userEngagementTracking = "Enabled"
    }
  }

  response_export_values = ["*"]
}

data "azapi_resource" "custom_domain" {
  type      = "Microsoft.Communication/emailServices/domains@2023-04-01"
  name      = var.custom_domain
  parent_id = azurerm_email_communication_service.example.id
  response_export_values = ["properties.verificationRecords"]
  depends_on = [azurerm_email_communication_service.example, azapi_resource.custom_domain]
}

data "azapi_resource_list" "sender_usernames" {
  type                   = "Microsoft.Communication/emailServices/domains/senderUsernames@2023-04-01-preview"
  parent_id              =   azapi_resource.custom_domain.id
  response_export_values = ["*"]
  depends_on = [
    //null_resource.sender_usernames
    azapi_update_resource.linked_domain
  ]
}



# root_domain = "sublimation.ws"
# cloudflare_zone_id = var.cloudflare_token_auth[ "sublimationws"].zoneid
module "domain_verification" {
  providers = {
    cloudflare = cloudflare
  }

  depends_on = [azapi_resource.custom_domain]

  source                = "./modules/dns_verification"
  domain_id             = azapi_resource.custom_domain.id
  cloudflare_zonid      = var.cloudflare_zone_id
  name                  = local.verification_records["Domain"]["name"]
  value = "\"${local.verification_records["Domain"]["value"]}\"" # TXT VALUE
  type                  = local.verification_records["Domain"]["type"]
  ttl                   = 3600
  record_type           = "Domain"
  initiate_verification = true
  az_cli_enabled        = true

  wait_for_success_verification  = true
  dns_verification_fail_silently = false
  dns_verification_max_retries   = 10
  dns_verification_retry_timeout = 60

  comment = "[azsmtp][domain][${var.build_preffix}] ${formatdate("YYYYMMDDhhmmss", timestamp())}"

}

module "dmarc_record" {
  count = length(var.dmark_record) > 0 ? 1 : 0

  providers = {
    cloudflare = cloudflare
  }

  depends_on = [azapi_resource.custom_domain]
  #   depends_on = [cloudflare_record.verification]


  source                        = "./modules/dns_verification"
  domain_id                     = azapi_resource.custom_domain.id
  cloudflare_zonid              = var.cloudflare_zone_id
  name                          = "_dmarc.${var.custom_domain}"
  value                         = "\"${var.dmark_record}\""
  type                          = "TXT"
  ttl                           = 3600
  record_type                   = "DMARC"
  initiate_verification         = false
  wait_for_success_verification = false

  comment = "[azsmtp][dmarc][${var.build_preffix}] ${formatdate("YYYYMMDDhhmmss", timestamp())}"

}

module "dkim_verification" {
  providers = {
    cloudflare = cloudflare
  }
  depends_on = [azapi_resource.custom_domain]

  source                = "./modules/dns_verification"
  domain_id             = azapi_resource.custom_domain.id
  cloudflare_zonid      = var.cloudflare_zone_id
  name                  = local.verification_records["DKIM"]["name"]
  value                 = local.verification_records["DKIM"]["value"]
  type                  = local.verification_records["DKIM"]["type"]
  ttl                   = local.verification_records["DKIM"]["ttl"]
  record_type           = "DKIM"
  initiate_verification = true
  az_cli_enabled        = true

  wait_for_success_verification  = true
  dns_verification_fail_silently = false
  dns_verification_max_retries   = 10
  dns_verification_retry_timeout = 60
  comment = "[azsmtp][dkim][${var.build_preffix}] ${formatdate("YYYYMMDDhhmmss", timestamp())}"

}

module "dkim2_verification" {
  providers = {
    cloudflare = cloudflare
  }
  depends_on = [azapi_resource.custom_domain]

  source                = "./modules/dns_verification"
  domain_id             = azapi_resource.custom_domain.id
  cloudflare_zonid      = var.cloudflare_zone_id
  name                  = local.verification_records["DKIM2"]["name"]
  value                 = local.verification_records["DKIM2"]["value"]
  type                  = local.verification_records["DKIM2"]["type"]
  ttl                   = local.verification_records["DKIM2"]["ttl"]
  record_type           = "DKIM2"
  initiate_verification = true
  az_cli_enabled        = true

  wait_for_success_verification  = true
  dns_verification_fail_silently = false
  dns_verification_max_retries   = 10
  dns_verification_retry_timeout = 60

  comment = "[azsmtp][dkim2][${var.build_preffix}] ${formatdate("YYYYMMDDhhmmss", timestamp())}"

}

# TODO: remove/merge with existing record
module "spf_verification" {
  providers = {
    cloudflare = cloudflare
  }
  depends_on = [azapi_resource.custom_domain]

  source                = "./modules/dns_verification"
  domain_id             = azapi_resource.custom_domain.id
  cloudflare_zonid      = var.cloudflare_zone_id
  name                  = local.verification_records["SPF"]["name"]
  #value = "\"${local.verification_records["SPF"]["value"]}\"" # TXT VALUE
  value = "\"v=spf1 include:spf.protection.outlook.com include:_spf.mx.cloudflare.net -all\""
  type                  = local.verification_records["SPF"]["type"]
  ttl                   = local.verification_records["SPF"]["ttl"]
  record_type           = "SPF"
  initiate_verification = true
  az_cli_enabled        = true

  wait_for_success_verification  = true
  dns_verification_fail_silently = false
  dns_verification_max_retries   = 10
  dns_verification_retry_timeout = 60

  comment = "[azsmtp][spf][${var.build_preffix}] ${formatdate("YYYYMMDDhhmmss", timestamp())}"
}

resource "null_resource" "check_domain_verification" {


  # for_each =  toset([
  #   for s in var.users_to_create: format("%s@%s",s.username,var.custom_domain)
  # ])

  # merged_list = merge({ for elem in concat(local.list1, local.list2) : elem.key => elem })

  provisioner "local-exec" {
    command = <<-EOF
        res=$(
          az communication email domain show \
            --resource-group "${ var.resource_group_name}" \
            --email-service-name "${azurerm_email_communication_service.example.name}" \
            --name "${var.custom_domain}"
        )
        echo "[check_domain_verification] $res"
    EOF
  }

  depends_on = [
    module.dkim_verification,
    module.dkim2_verification,
    module.dmarc_record,
    module.domain_verification,
    module.spf_verification
  ]
}

resource "azurerm_communication_service" "example" {
  name                = "subappsmtp-communication-service-${var.build_preffix}"
  resource_group_name =   var.resource_group_name
  data_location       = var.data_location
  depends_on = [ azapi_resource.custom_domain ]

}


resource "azapi_update_resource" "linked_domain" {
  depends_on = [ null_resource.check_domain_verification ]
  #count = 0
  type        = "Microsoft.Communication/communicationServices@2024-09-01-preview"
  resource_id = azurerm_communication_service.example.id
  # parent_id = azurerm_resource_group.default.id
  body = {
    properties = {
      linkedDomains = [
        "${azapi_resource.custom_domain.id}"
      ]
    }
  }
  response_export_values = ["*"]


  timeouts {
    create = "10m"
    delete = "15m"
    read   = "5m"
  }

}


module "entra_app" {
  source = "./modules/entra_app"
  scope = azurerm_communication_service.example.id
  display_name = "subappsmtp-entra-app-${var.build_preffix}"
  depends_on = [ azurerm_communication_service.example , azapi_update_resource.linked_domain]
}


resource "null_resource" "send_email" {
  count = length(var.smtp_test_email_resipient) > 0 ? 1 : 0

  # for_each =  toset([
  #   for s in var.users_to_create: format("%s@%s",s.username,var.custom_domain)
  # ])

  # merged_list = merge({ for elem in concat(local.list1, local.list2) : elem.key => elem })

  provisioner "local-exec" {
    command = <<-EOF
        python3  ${path.module}/scripts/send_email.py \
            -s "${local.smtp_server_host}" \
            -r ${local.smtp_server_port} \
            -u "${local.smtp_username}" \
            --smtp_password="${module.entra_app.client_secret}" \
            -f "${local.from_email}"  \
            -t "${var.smtp_test_email_resipient}"
    EOF
  }

  depends_on = [module.entra_app]
}

