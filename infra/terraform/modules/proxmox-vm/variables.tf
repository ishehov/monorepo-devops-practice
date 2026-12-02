variable "name" {
  description = "Proxmox VM name"
  type        = string
}

variable "vm_id" {
  description = "Proxmox VM id"
  type        = number
}

variable "ipv4_cidr" {
  description = "Proxmox VM static IPv4 address with prefix"
  type        = string

  validation {
    condition     = can(cidrhost(var.ipv4_cidr, 0))
    error_message = "ipv4_cidr must look like 192.168.1.200/24."
  }
}

variable "gateway" {
  description = "Router's IP"
  type        = string
}

variable "image_file_id" {
  description = "Proxmox image file ID from proxmox-shared"
  type        = string
}

# Not used yet: main.tf still calls file("~/.ssh/id_ed25519.pub"). Phase 1 switches it to
# trimspace(var.ssh_public_key) and removes this ignore (see docs/STATUS.md open items).
# tflint-ignore: terraform_unused_declarations
variable "ssh_public_key" {
  description = "SSH public key"
  type        = string
}

variable "cores" {
  description = "Number of VM cores"
  type        = number
  default     = 2
}

variable "memory_mb" {
  description = "VM RAM"
  type        = number
  default     = 2048
}

variable "disk_gb" {
  description = "VM disk"
  type        = number
  default     = 20
}

variable "tags" {
  description = "For inventory grouping"
  type        = list(string)
  default     = []
}

variable "node_name" {
  description = "Node name"
  type        = string
  default     = "pve"
}

variable "datastore_id" {
  description = "Datastore ID"
  type        = string
  default     = "local-lvm"
}

variable "bridge" {
  description = "Bridge"
  type        = string
  default     = "vmbr0"
}