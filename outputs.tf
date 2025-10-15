
output "smtp_server_host" {
  value = local.smtp_server_host
}

output "smtp_server_port" {
  value = local.smtp_server_port
}


output "smtp_username" {
  value = "${azurerm_communication_service.example.name}|${module.entra_app.client_id}|${ module.entra_app.tenant_id}"
}


output "smtp_password" {
  description = "Run for view: echo  $(terraform output -raw smtp_password)"
  value = module.entra_app.client_secret
  sensitive = true
}

# https://en.wikipedia.org/wiki/Email_address#Syntax
# output "sender_usernames" {
#    value = [for s in data.azapi_resource_list.sender_usernames.output: format("%s<%s@%s>",s.properties.displayName, s.properties.username,"${var.custom_domain}") ]
# }

# output "sender_usernames" {
#    value = data.azapi_resource_list.sender_usernames.output
#   # [for s in data.azapi_resource_list.sender_usernames.output: format("%s<%s@%s>",s.properties.displayName, s.properties.username,"${var.custom_domain}") ]
# }

output "sender_usernames" {
  value = [
    for s in data.azapi_resource_list.sender_usernames.output.value :
    format("%s<%s@%s>", s.properties.displayName, s.properties.username, var.custom_domain)
  ]
}


output "custom_domain_resource_id" {
  value = data.azapi_resource.custom_domain.id
}

