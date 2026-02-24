variable "host_os" { # Variable defining the host operating system
  description = "The operating system of the host" # Human-readable description
  type        = string # Type constraint (string)
}
variable "AWS_REGION" {
  default = "eu-central-1" # Default AWS region for resources
}
