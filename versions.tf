terraform {
  required_version = "~>1.13"

  required_providers {

    azurerm = {
      source = "hashicorp/azurerm"
      version = "4.47.0"
    }


    azapi = {
      source = "Azure/azapi"
      version = "2.7.0"
    }


    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "5.11.0"
    }


    azuread = {
      source = "hashicorp/azuread"
      version = "3.6.0"
    }
  }


  # backend "azurerm" {

  # }
}

