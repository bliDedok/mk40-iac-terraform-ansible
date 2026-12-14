variable "project_id" {
  description = "ID project Google Cloud"
  type        = string
}

variable "region" {
  description = "Region Google Cloud"
  type        = string
  default     = "us-central1"
}

variable "zone" {
  description = "Zona penempatan virtual machine"
  type        = string
  default     = "us-central1-f"
}

variable "machine_type" {
  description = "Tipe virtual machine"
  type        = string
  default     = "e2-micro"
}

variable "student_identifier" {
  description = "I-Made-Dedy-Wanditya-42430042"
  type        = string
}

variable "ssh_public_key_path" {
  description = "Lokasi SSH public key"
  type        = string
  default     = "~/.ssh/mk40_iac_key.pub"
}

variable "admin_ipv4" {
  description = "Alamat IPv4 publik untuk akses praktikum"
  type        = string

  validation {
    condition     = can(cidrnetmask("${var.admin_ipv4}/32"))
    error_message = "Masukkan alamat IPv4 yang valid tanpa /32."
  }
}