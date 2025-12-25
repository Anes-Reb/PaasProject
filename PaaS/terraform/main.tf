terraform {
  required_providers {
    proxmox = {
      source  = "Telmate/proxmox"
      version = "3.0.2-rc04"
    }
  }
}

provider "proxmox" {
  pm_api_url          = var.pm_api_url
  pm_api_token_id     = var.pm_api_token_id
  pm_api_token_secret = var.pm_api_token_secret
  pm_tls_insecure     = true
}


module "vm" {
  source    = "./modules/vm"
  count     = var.vm_type == "vm" ? 1 : 0
  vm_type   = var.vm_type
  framework = var.framework
  git_url   = var.git_url
  pm_node   = var.pm_node
  pm_api_token_id     = var.pm_api_token_id
  pm_api_token_secret = var.pm_api_token_secret
}

module "lxc" {
  source    = "./modules/lxc"
  count     = var.vm_type == "lxc" ? 1 : 0
  vm_type   = var.vm_type
  framework = var.framework
  git_url   = var.git_url
  pm_node   = var.pm_node
  pm_api_token_id     = var.pm_api_token_id
  pm_api_token_secret = var.pm_api_token_secret
}
