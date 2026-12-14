# Mengambil IP publik VM Google Cloud
locals {
  vm_public_ip = google_compute_instance.lab.network_interface[0].access_config[0].nat_ip
}

# Menampilkan IP publik VM
output "vm_public_ip" {
  description = "Alamat IPv4 publik server hasil provisioning"
  value       = local.vm_public_ip
}

# Menampilkan perintah SSH
output "ssh_connection_command" {
  description = "Perintah SSH menuju server"
  value       = "ssh -i ~/.ssh/mk40_iac_key ubuntu@${local.vm_public_ip}"
}

# Membuat inventory Ansible secara otomatis
resource "local_file" "ansible_inventory" {
  filename        = "${path.module}/../ansible/inventory.ini"
  file_permission = "0600"

  content = <<-EOT
    [target_servers]
    ${local.vm_public_ip} ansible_user=ubuntu ansible_ssh_private_key_file=~/.ssh/mk40_iac_key
  EOT
}