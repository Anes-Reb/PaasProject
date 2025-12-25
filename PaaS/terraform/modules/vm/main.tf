terraform {
  required_providers {
    proxmox = {
      source  = "Telmate/proxmox"
      version = "3.0.2-rc04"
    }
  }
}

# Create VM using QEMU + Cloud-init
resource "proxmox_vm_qemu" "this" {
  name        = "vm-${var.framework}"
  target_node = var.pm_node
  kvm = false
  memory      = 2048
  cpu {
    cores = 2
  }

  # Clone from template (recommended)
  clone = "template-ubuntu"

  os_type = "cloud-init"

  # Cloud-init credentials
  ciuser     = "root"
  cipassword = "anes1234"

  # Disk
  disk {
    slot = "scsi0"
    size    = "10G"
    type = "disk"
    storage = "local-lvm"
  }

  # Network
network {
  id = 0
  bridge = "vmbr0"   # whatever you use
  model  = "virtio"
}


  # SSH key for provisioning (omitted if not present)
  sshkeys = ""
}

# Wait for the VM to get an IP
data "null_data_source" "vm_ip_wait" {
  depends_on = [proxmox_vm_qemu.this]
  inputs = {
    ip = proxmox_vm_qemu.this.default_ipv4_address
  }
}

# Copy deployment scripts
resource "null_resource" "copy_scripts" {
  depends_on = [proxmox_vm_qemu.this]

  provisioner "file" {
    source      = "${path.module}/../../scripts/"
    destination = "/root/"
  }

  connection {
    type        = "ssh"
    host        = proxmox_vm_qemu.this.default_ipv4_address
    user        = "root"
    private_key = ""
  }
}

# Run install + deploy scripts
resource "null_resource" "deploy_app" {
  depends_on = [null_resource.copy_scripts]

  provisioner "remote-exec" {
    inline = [
      "bash /root/install_framework.sh ${var.framework}",
      "bash /root/deploy_app.sh ${var.git_url}"
    ]
  }

  connection {
    type        = "ssh"
    host        = proxmox_vm_qemu.this.default_ipv4_address
    user        = "root"
    private_key = ""
  }
}
