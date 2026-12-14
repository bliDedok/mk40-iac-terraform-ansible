# Lab 6 · Infrastructure as Code dengan Terraform dan Ansible

**DevOps (MK40) · Pertemuan 11 · Teknologi Informasi, Universitas Pendidikan Nasional**

Dalam praktikum ini saya membangun server Campus Helpdesk API di Google Cloud, menghapusnya, lalu membangunnya kembali dari kode yang sama. Setelah server kedua siap, saya mengganti layanan demo dengan aplikasi FastAPI dan memperketat akses SSH. Pada pengujian terakhir, Ansible melaporkan `changed=0` dan endpoint `/api/incidents` mengembalikan dua tiket dengan status HTTP 200.

## 1. Identitas praktikan dan arsitektur IaC

| Keterangan | Hasil praktikum |
|---|---|
| Nama | I Made Dedy Wanditya |
| NIM | 42430042 |
| Repositori GitHub | [bliDedok/mk40-iac-terraform-ansible](https://github.com/bliDedok/mk40-iac-terraform-ansible) |
| Penyedia cloud | Google Cloud Platform, Compute Engine |
| Server | Ubuntu 24.04 LTS, `e2-micro`, disk 10 GB, zona `us-central1-f` |
| Jaringan | VPC khusus dengan subnet `10.10.0.0/24` di `us-central1` |
| Waktu pembangunan ulang yang tercatat | **11 menit 24 detik** dari awal `terraform apply` hingga Ansible selesai, termasuk jeda SSH |
| Durasi total dari awal penghapusan hingga API merespons | Tidak diukur secara terpisah |

### Alur penyediaan server

1. Dari Mac, saya menjalankan Terraform untuk membuat VPC, subnet, dua aturan firewall dan satu VM. Aturan firewall Google Cloud membatasi akses TCP ke port 22 dan 8080 dari alamat IPv4 administrator dengan awalan jaringan `/32`.
2. Terraform mengambil IP publik VM dan menulisnya ke `ansible/inventory.ini`. Berkas lokal ini merupakan resource keenam yang tercatat di Terraform.
3. Ansible terhubung sebagai `ubuntu` melalui SSH. Role `docker_server` memasang Docker dan UFW, menyiapkan akun `devops_ops`, serta menjalankan kontainer aplikasi.
4. Saya menguji layanan dari Mac melalui port 8080. Pada tahap awal, kontainer demo memberikan respons teks. Pada tahap mandiri, FastAPI mengembalikan data tiket dalam format JSON.

Konfigurasi dapat ditelusuri melalui [infrastruktur Google Cloud](terraform/main.tf), [output dan inventaris](terraform/outputs.tf), [playbook](ansible/site.yml), [tugas Ansible](ansible/roles/docker_server/tasks/main.yml), serta [handler SSH](ansible/roles/docker_server/handlers/main.yml).

## 2. Analisis konseptual Infrastructure as Code

### 2.1 Pembagian tugas Terraform dan Ansible

Terraform mengatur sumber daya cloud beserta hubungan antarsumber daya. Sebagai contoh, VM menggunakan subnet yang merujuk pada VPC. Dari referensi tersebut, Terraform menentukan urutan pembuatan dan penghapusan. Setelah VM siap, Ansible memeriksa kondisi di dalam Ubuntu dan menerapkan konfigurasi yang diperlukan.

Manfaat pembagian ini terlihat ketika alamat publik berubah setelah pembangunan ulang. Terraform memperbarui inventaris dengan alamat baru sehingga playbook yang sama dapat mengonfigurasi VM pengganti. Jika seluruh proses ditulis dalam skrip Bash, saya perlu menyusun sendiri pemeriksaan keberadaan setiap sumber daya, urutan dependensi, dan kondisi saat perintah perlu dijalankan ulang.

### 2.2 Peran Terraform state

Berkas `terraform.tfstate` menghubungkan alamat resource dalam kode, misalnya `google_compute_instance.lab`, dengan objek yang dikelola di Google Cloud. Saat menyusun rencana, Terraform menggunakan pemetaan tersebut untuk memeriksa kondisi sumber daya dan membandingkannya dengan konfigurasi.

Jika state hilang, VM dapat tetap berjalan sementara Terraform kehilangan pemetaannya. Penerapan berikutnya bisa mencoba membuat objek yang sudah ada. Penyuntingan manual juga berisiko mengaitkan konfigurasi dengan objek yang salah. Dalam praktikum ini saya memeriksa daftar resource dari direktori `terraform/` menggunakan `terraform state list`. Berkas state, cadangannya, dan `terraform.tfvars` dikecualikan dari Git melalui [aturan repositori](.gitignore).

### 2.3 Pembuktian idempotensi

Sebuah konfigurasi bersifat idempoten jika penerapan berulang dengan masukan dan kondisi target yang sama menghasilkan keadaan akhir yang tetap. Modul `apt` memeriksa paket yang terpasang, `user` memeriksa akun dan keanggotaan grup, `ufw` memeriksa aturan firewall, dan `lineinfile` memeriksa baris konfigurasi SSH.

| Konfigurasi | Eksekusi | ok | changed | unreachable | failed |
|---|---|---:|---:|---:|---:|
| Layanan demo | Pertama | 10 | 8 | 0 | 0 |
| Layanan demo | Kedua | 10 | 0 | 0 | 0 |
| FastAPI dan pengamanan SSH | Pertama | 24 | 8 | 0 | 0 |
| FastAPI dan pengamanan SSH | Kedua | 23 | 0 | 0 | 0 |

Pada eksekusi pertama setelah pengamanan SSH, perubahan pada `sshd_config` memicu handler `Restart SSH Service`. Saat playbook dijalankan ulang, kedua baris konfigurasi sudah sesuai. Handler tidak dipanggil lagi sehingga jumlah tugas yang berhasil turun dari 24 menjadi 23. Ansible tetap dapat membuka sesi SSH baru.

## 3. Bukti screenshot dan logbook pengujian

| Kode uji | Skenario | Bukti | Hasil pengamatan | Status |
|---|---|---|---|---|
| IAC-01 | Penyediaan infrastruktur | [SC-01](#sc-01) | Terraform menambahkan enam resource dan menampilkan IP publik VM. | PASS |
| IAC-02 | Pemeriksaan state dan VM | [SC-02](#sc-02) | Enam resource tercatat di state dan Compute Engine menampilkan VM berstatus `Running`. | PASS |
| IAC-03 | Idempotensi Ansible | [SC-03](#sc-03) | Nilai `changed` turun dari 8 menjadi 0. Kedua eksekusi menghasilkan `failed=0`. | PASS |
| IAC-04 | Akun non-root, Docker dan UFW | [SC-04](#sc-04) | Akun `devops_ops` berada di grup Docker. Kontainer berjalan, UFW aktif, dan layanan merespons HTTP 200. | PASS |
| IAC-05 | Penghapusan dan pembangunan ulang | [SC-05](#sc-05) | Enam resource dihapus dan dibuat kembali. Ansible berhasil mengonfigurasi VM baru dan layanan demo merespons HTTP 200. | PASS |
| IAC-06 | API khusus dan pengamanan SSH | [SC-06](#sc-06) | Login root dan autentikasi kata sandi dinonaktifkan. Eksekusi ulang menghasilkan `changed=0` dan API mengembalikan dua tiket. | PASS |

### SC-01

**Penyediaan infrastruktur.** Hasil `terraform apply` menunjukkan enam resource baru, tanpa perubahan atau penghapusan. Terraform juga menampilkan alamat publik untuk koneksi SSH.

![Hasil terraform apply dan output alamat IP publik VM pertama](docs/screenshots/sc01-tahap1-terraform-plan-apply.png)

### SC-02

**Pencocokan VM dengan state.** Saya mencocokkan VM yang berstatus `Running` di Compute Engine dengan daftar resource Terraform. Alamat IP dari `terraform output vm_public_ip` sama dengan hasil penerapan awal.

![VM aktif di Compute Engine dan daftar enam resource pada Terraform state](docs/screenshots/sc02-tahap2-cloud-vm-state.png)

### SC-03

**Eksekusi playbook dua kali.** Kedua bagian `PLAY RECAP` memperlihatkan bahwa delapan perubahan pada eksekusi awal tidak diulangi saat konfigurasi sudah sesuai.

![Perbandingan dua eksekusi Ansible dengan changed delapan lalu nol](docs/screenshots/sc03-tahap4-ansible-idempotency.png)

### SC-04

**Verifikasi server dengan akun operasional.** Perintah `id` menunjukkan keanggotaan grup `docker` untuk akun `devops_ops`. Perintah `docker ps` menampilkan kontainer yang berjalan. UFW mengizinkan TCP pada port 22 dan 8080, sedangkan permintaan HTTP mengembalikan teks `Campus Helpdesk API – Demo Lab 6`.

![Respons HTTP dan hasil pemeriksaan akun devops_ops, Docker, serta UFW](docs/screenshots/sc04-tahap4-verify-server-nonroot.png)

### SC-05

**Uji pembangunan ulang.** Setelah Terraform menghapus enam resource, saya menerapkan kembali konfigurasi yang sama. Koneksi SSH awal mengalami timeout. Percobaan berikutnya berhasil dan Ansible menyelesaikan konfigurasi dengan `ok=10`, `changed=8`, serta `failed=0`. Pengujian HTTP pada alamat baru mengembalikan pesan demo yang sama dengan SC-04.

![Penghapusan, pembuatan ulang, hasil Ansible dan respons HTTP pada VM pengganti](docs/screenshots/sc05-tahap5-destroy-reprovision.png)

### SC-06

**Aplikasi Campus Helpdesk dan pengamanan SSH.** Saya mengganti kontainer demo dengan [aplikasi FastAPI](app/main.py). [Dockerfile](app/Dockerfile) memasang dependensi pada tahap pertama dan menyalin lingkungan Python beserta kode aplikasi ke tahap kedua. Ansible menentukan tag image dari isi tiga berkas aplikasi sehingga berkas yang sama dapat menggunakan kembali image yang sudah tersedia.

Ansible menyiapkan direktori `/opt/helpdesk-data` milik `devops_ops:devops_ops` dan memasangnya ke kontainer. Direktori ini tetap tersedia ketika kontainer diganti selama disk VM masih ada. Dua tiket contoh pada pengujian berasal dari kode aplikasi.

| Endpoint | Hasil verifikasi |
|---|---|
| `GET /healthz` | Playbook memeriksa HTTP 200 dan nilai `status` sebesar `ok`. |
| `GET /api/incidents` | Pengujian dari Mac menghasilkan HTTP 200, nama praktikan, NIM 42430042, tiket INC-001 di Perpustakaan dan INC-002 di Laboratorium TI. |

Konfigurasi efektif menunjukkan `PermitRootLogin no`, `PasswordAuthentication no` dan `PubkeyAuthentication yes`. Setelah sesi lama ditutup, Ansible berhasil terhubung kembali menggunakan kunci SSH. Eksekusi kedua selesai dengan `ok=23`, `changed=0`, `unreachable=0` dan `failed=0`.

![Hasil pengamanan SSH, rekap Ansible kedua dan respons JSON endpoint insiden](docs/screenshots/sc06-tahap6-mandiri-ssh-hardening.png)

### Pembersihan akhir

Setelah seluruh pengujian selesai, saya menjalankan `terraform destroy` untuk menghapus VM, dua aturan firewall, subnet, VPC, serta inventaris lokal yang dibuat Terraform. Terminal menampilkan `Destroy complete! Resources: 6 destroyed.` Pemeriksaan terakhir dengan `terraform state list` menghasilkan daftar kosong. Alamat IP pada screenshot merupakan catatan saat pengujian berlangsung.
