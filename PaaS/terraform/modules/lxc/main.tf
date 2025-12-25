terraform {
  required_providers {
    proxmox = {
      source  = "telmate/proxmox"
      version = "3.0.2-rc04"
    }
  }
}

# Create LXC container
resource "proxmox_lxc" "this" {
  hostname    = "lxc-${var.framework}"
  ostemplate  = "local:vztmpl/ubuntu-22.04-standard_22.04-1_amd64.tar.zst"
  target_node = "anesreb"

  unprivileged = true

  cores  = 2
  memory = 1024
  password = "anes1234"   # LXC uses root password

  # SSH public key injection (omitted if not present)
  ssh_public_keys = ""

  rootfs {
    storage = "local-lvm"
    size    = "8G"
  }

  network {
    name   = "eth0"
    bridge = "vmbr0"
    ip     = "dhcp"
  }

  features {
    nesting = true
  }
}

# Copy deployment scripts
resource "null_resource" "copy_scripts" {
  depends_on = [proxmox_lxc.this]

  provisioner "file" {
    source      = "${path.module}/../../scripts/"
    destination = "/root/"
  }

  connection {
    type        = "ssh"
    host        = proxmox_lxc.this.network[0].ip
    user        = "root"
    private_key = ""
  }
}

# Run installation scripts
resource "null_resource" "deploy_app" {
  depends_on = [null_resource.copy_scripts]

  provisioner "remote-exec" {
    inline = [
      "bash /root/install_framework.sh ${var.framework}",
      "bash /root/deploy_app.sh ${var.git_url}"
    ]

    connection {
      type        = "ssh"
      host        = proxmox_lxc.this.network[0].ip
      user        = "root"
      private_key = ""
    }
  }
}
