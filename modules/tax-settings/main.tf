# The company's tax details on every AWS invoice of the Organization.
#
# AWS writes the buyer's name, address and VAT number on its VAT invoices
# from each account's tax settings. Without them the member accounts'
# invoices named "test-dev, 89 Döbelnsgatan", not the company, which is not
# a valid basis for bokföring or the VAT deduction. This registers the
# company in the management account and turns tax inheritance on, so every
# member account (now and later) uses the same details.
#
# The AWS provider has no resource for tax settings, so the reviewed apply
# runs the Tax Settings API through the AWS CLI. It runs again whenever a
# value below changes. Both calls are idempotent. Already issued invoices
# keep their old details; the next ones carry these.

locals {
  registration = {
    registrationId   = var.vat_number
    registrationType = "VAT"
    legalName        = var.legal_name
    legalAddress = {
      addressLine1  = var.address_line1
      city          = var.city
      stateOrRegion = var.state_or_region
      postalCode    = var.postal_code
      countryCode   = var.country_code
    }
  }
}

resource "terraform_data" "tax_registration" {
  triggers_replace = [jsonencode(local.registration), var.management_account_id]

  provisioner "local-exec" {
    interpreter = ["bash", "-c"]
    environment = {
      ENTRY      = jsonencode(local.registration)
      ACCOUNT_ID = var.management_account_id
    }
    command = <<-EOT
      set -euo pipefail
      aws taxsettings put-tax-registration --region us-east-1 \
        --account-id "$ACCOUNT_ID" --tax-registration-entry "$ENTRY"
      aws taxsettings put-tax-inheritance --region us-east-1 --heritage-status OptIn
    EOT
  }
}
