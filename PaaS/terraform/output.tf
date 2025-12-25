output "vm_ip" {
  value = length(module.vm) > 0 ? module.vm[0].vm_ip : ""
}

output "lxc_ip" {
  value = length(module.lxc) > 0 ? module.lxc[0].lxc_ip : ""
}
