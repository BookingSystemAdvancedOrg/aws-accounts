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
