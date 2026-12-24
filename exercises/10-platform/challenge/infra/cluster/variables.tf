variable "nodes" {
  description = "Number of nodes of the cluster. Leave it unset to use the value of the workspace."
  type        = number
  default     = null

  validation {
    condition     = var.nodes == null ? true : var.nodes >= 1 && var.nodes <= 3 && floor(var.nodes) == var.nodes
    error_message = "nodes must be a whole number between 1 and 3."
  }
}

variable "cpus" {
  description = "Number of CPUs of each node."
  type        = number
  default     = 2

  validation {
    condition     = var.cpus >= 2 && var.cpus <= 8 && floor(var.cpus) == var.cpus
    error_message = "cpus must be a whole number between 2 and 8: Kubernetes needs at least 2."
  }
}

variable "memory_mb" {
  description = "Memory of each node, in MB."
  type        = number
  default     = 3072

  validation {
    condition     = var.memory_mb >= 2048 && var.memory_mb <= 8192 && floor(var.memory_mb) == var.memory_mb
    error_message = "memory_mb must be a whole number between 2048 and 8192."
  }
}
