variable "role_name" {
  description = "Name of the invoice reader role in the management account."
  type        = string
  default     = "booqy-invoice-reader"
}

variable "trusted_role_arns" {
  description = "IAM role ARNs (the finance-rollup execution roles) allowed to assume the reader role. Each must exist when the role is created."
  type        = list(string)

  validation {
    condition     = length(var.trusted_role_arns) > 0 && alltrue([for a in var.trusted_role_arns : can(regex("^arn:aws:iam::[0-9]{12}:role/[A-Za-z0-9+=,.@_/-]+$", a))])
    error_message = "trusted_role_arns must be a non-empty list of IAM role ARNs."
  }
}
