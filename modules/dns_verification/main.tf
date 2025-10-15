

resource "cloudflare_dns_record" "default" {
  zone_id = var.cloudflare_zonid

  content = var.value
  name            = var.name
  proxied = false
  # settings = {
  #   ipv4_only = true
  #   ipv6_only = true
  # }
  # tags = ["owner:dns-team"]
  ttl             = var.ttl
  type            = var.type
  comment         = var.comment

  lifecycle {
    ignore_changes = all
  }
}


#
# resource "cloudflare_record" "default" {
#   provider = cloudflare
#   #for_each        = local.verification_records
#   allow_overwrite = true
#   zone_id         = var.cloudflare_zonid
#
#   value           = var.value
#   type            = var.type
#   ttl             = var.ttl
#   proxied         = false
#   comment         = "terraform automation"
# }
#


resource "azapi_resource_action" "initiate_verification" {
  count = var.initiate_verification ? 1 : 0

  # Updated to the latest preview API version
  type = "Microsoft.Communication/emailServices/domains@2023-04-01"
  #type = "Microsoft.Communication/emailServices/domains@2024-09-01-preview"
  resource_id            = var.domain_id
  action                 = "initiateVerification"
  response_export_values = ["*"]

  body = {
    verificationType = var.record_type
  }

  depends_on = [
    cloudflare_dns_record.default
  ]
}




resource "null_resource" "dns_verification_status" {
  # count = var.wait_for_success_verification?1:0
  # Define any dependencies or triggers that determine when this resource should run
  depends_on = [azapi_resource_action.initiate_verification]

  # Use the local-exec provisioner to run an inline Bash script
  provisioner "local-exec" {
    command = <<-EOF
      #!/bin/bash

      if [ "${var.wait_for_success_verification?1:0}" -eq 0 ]; then
          echo "${var.record_type} Verification skipped!"
          exit 0 
      fi

      if [ "${var.az_cli_enabled?1:0}" -eq 0 ]; then
          echo "${var.record_type} az cli disabled!" 
          exit 0 
      fi

      # Azure Portal notification:  
      # Custom domain(s) pending verification. This process can take up to 15-20 mins to complete.
      # Please click Refresh to see the latest status of your domain.

      max_retries=${var.dns_verification_max_retries}
      retry_interval=${var.dns_verification_retry_timeout}

      # Implement a for loop to wait for the API to become available
      i=0
      while [ $i -lt $max_retries ]; do
        response=$(
                # az resource show --ids ${var.domain_id}  --query "properties.verificationStates.{${var.record_type} : ${var.record_type}}| length(values(@) | [?status != 'Verified'])"

                az resource show --ids ${var.domain_id} \
                    --query "properties.verificationStates.{${var.record_type} : ${var.record_type}} | length(values(@) | [?status != 'Verified'])"
        )
        if [ "$response" -eq 0 ]; then
            echo "${var.record_type} Verification finished!"
            exit 0 
        fi


        echo "[FAILRESP] $response"

        # If the API is not accessible, wait for a few seconds before retrying
        echo "Verification in progress [${var.record_type}]. Retrying in $retry_interval seconds (attempt $((i+1))/$max_retries)."
        sleep $retry_interval

        # Increment the loop counter
        i=$((i+1))
      done

      # If the loop completes without success, exit with an error
      echo "Timeout reached. Unable to check verification status."

      # RESP=$(
      # az communication email domain show \
      #         --resource-group $RG \
      #          --email-service-name subappsmtp-email-communication-service-d6867569 \
      #         --name sublimation.ws
      # )
      exit ${var.dns_verification_fail_silently?0:1}
    EOF
  }
}

