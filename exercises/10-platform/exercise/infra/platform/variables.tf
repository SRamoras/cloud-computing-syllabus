variable "namespace" {
  description = "Namespace of the voting app."
  type        = string
  default     = "voting"

  validation {
    condition     = can(regex("^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$", var.namespace))
    error_message = "namespace must be 1 to 63 lowercase letters, digits or hyphens, and start and end with a letter or digit."
  }
}

variable "envoy_gateway_version" {
  description = "Version of the Envoy Gateway chart."
  type        = string
  default     = "v1.9.3"

  validation {
    condition     = can(regex("^v[0-9]+\\.[0-9]+\\.[0-9]+$", var.envoy_gateway_version))
    error_message = "envoy_gateway_version must be an exact version, for example v1.9.3."
  }
}
