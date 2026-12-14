locals {
  vm_name = "campus-helpdesk-api-${var.student_identifier}"
}

# 1. Virtual Private Cloud
resource "google_compute_network" "lab" {
  name                    = "mk40-vpc-${var.student_identifier}"
  auto_create_subnetworks = false
}

# 2. Subnet
resource "google_compute_subnetwork" "lab" {
  name          = "mk40-subnet-${var.student_identifier}"
  ip_cidr_range = "10.10.0.0/24"
  region        = var.region
  network       = google_compute_network.lab.id
}

# 3. Firewall SSH
resource "google_compute_firewall" "ssh" {
  name      = "mk40-ssh-${var.student_identifier}"
  network   = google_compute_network.lab.name
  direction = "INGRESS"

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = ["${var.admin_ipv4}/32"]
  target_tags   = ["mk40-lab6"]
}

# 4. Firewall API
resource "google_compute_firewall" "api" {
  name      = "mk40-api-${var.student_identifier}"
  network   = google_compute_network.lab.name
  direction = "INGRESS"

  allow {
    protocol = "tcp"
    ports    = ["8080"]
  }

  source_ranges = ["${var.admin_ipv4}/32"]
  target_tags   = ["mk40-lab6"]
}

# 5. Virtual Machine
resource "google_compute_instance" "lab" {
  name         = local.vm_name
  machine_type = var.machine_type
  zone         = var.zone

  tags = ["mk40-lab6"]

  boot_disk {
    auto_delete = true

    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2404-lts-amd64"
      size  = 10
      type  = "pd-standard"
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.lab.id

    access_config {}
  }

  metadata = {
    ssh-keys               = "ubuntu:${trimspace(file(pathexpand(var.ssh_public_key_path)))}"
    block-project-ssh-keys = "true"
  }

  labels = {
    project = "mk40-lab6"
    student = var.student_identifier
  }
}