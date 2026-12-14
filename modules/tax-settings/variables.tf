variable "management_account_id" {
  description = "The management (payer) account the registration is made for; member accounts inherit it."
  type        = string
}

variable "vat_number" {
  description = "The company's VAT registration number (momsregistreringsnummer), SE + organisationsnummer + 01."
  type        = string

  validation {
    condition     = can(regex("^SE[0-9]{10}01$", var.vat_number))
    error_message = "A Swedish VAT number is SE, the 10 digit organisationsnummer and 01."
  }
}

variable "legal_name" {
  type = string
}

variable "address_line1" {
  type = string
}

variable "city" {
  type = string
}

variable "state_or_region" {
  type = string
}

variable "postal_code" {
  type = string
}

variable "country_code" {
  type    = string
  default = "SE"
}
