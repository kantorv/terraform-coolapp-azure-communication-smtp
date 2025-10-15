locals {
  verification_records = data.azapi_resource.custom_domain.output.properties.verificationRecords
  #sender_usernames = [for s in data.azapi_resource_list.sender_usernames.output: format("%s@%s",s.properties.username,"${var.cloudflare_token_auth["sublimationws"].domain}") ]
  sender_usernames = [
    for s in data.azapi_resource_list.sender_usernames.output.value :
    format("%s<%s@%s>", s.properties.displayName, s.properties.username, var.custom_domain)
  ]


  smtp_username = "${azurerm_communication_service.example.name}|${module.entra_app.client_id}|${ module.entra_app.tenant_id}"
  smtp_password = module.entra_app.client_secret


  smtp_server_host = "smtp.azurecomm.net"
  smtp_server_port = 587

  from_email = "DoNotReply@${var.custom_domain}"

}

