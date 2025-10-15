terraform {
  required_version = "~>1.13"

  required_providers {

    azapi = {
      source = "Azure/azapi"
      version = "2.7.0"
    }

    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "5.11.0"
    }



  }


  # backend "azurerm" {

  # }
}

