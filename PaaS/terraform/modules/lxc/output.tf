output "lxc_ip" {
  value = proxmox_lxc.this.network[0].ip
}
