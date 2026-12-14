module "organizations" {
  source = "./modules/organizations"

  workloads_ou_id      = var.workloads_ou_id
  customers            = var.customers
  billing_email_domain = var.billing_email_domain
}

module "identity_center" {
  source = "./modules/identity-center"

  customers         = var.customers
  customer_users    = var.customer_users
  user_email_domain = var.user_email_domain
  billing_readers   = var.billing_readers

  # customer -> { dev_account_id, prod_account_id }
  customer_accounts = module.organizations.customer_accounts
}

# Lets the Booqy platform's finance-rollup (dev and prod) list the AWS
# invoices, which the management account receives for the whole Organization.
module "invoice_reader" {
  source = "./modules/invoice-reader"

  trusted_role_arns = var.invoice_reader_trusted_role_arns
}

# The company's name, address and VAT number on every AWS invoice of the
# Organization (registered here, inherited by every member account).
data "aws_caller_identity" "management" {}

module "tax_settings" {
  source = "./modules/tax-settings"

  management_account_id = data.aws_caller_identity.management.account_id
  vat_number            = var.company_tax.vat_number
  legal_name            = var.company_tax.legal_name
  address_line1         = var.company_tax.address_line1
  city                  = var.company_tax.city
  state_or_region       = var.company_tax.state_or_region
  postal_code           = var.company_tax.postal_code
}
