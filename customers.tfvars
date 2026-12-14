# One entry per customer. Adding a string here creates:
#   - 1 OU under workloads/<customer>
#   - 2 accounts: <customer>-dev and <customer>-prod
customers = [
  "test",
]

# Per-customer Identity Center usernames.
#   a-<name>  -> added to <customer>-admin group      -> AdministratorAccess in dev+prod
#   d-<name>  -> added to <customer>-developer group   -> PowerUserAccess in dev+prod
# NOTE: the same username can be listed under multiple customers -- it's
# still one Identity Center identity, just added to each customer's groups.
customer_users = {
  test = [
    "a-lamo",
    "d-zach",
    "d-arya",
  ]
}

# Read-only AWS billing (bills, invoices, payments) in the management account.
# Each name must also be in customer_users above.
billing_readers = [
  "a-lamo",
  "d-arya",
]

# Roles that may assume booqy-invoice-reader in the management account
# (invoicing:ListInvoiceSummaries and GetInvoicePDF only): Booqy's
# finance-rollup in dev and prod, and prod's console Lambda, the one that
# saves each AWS invoice PDF to Google Drive.
invoice_reader_trusted_role_arns = [
  "arn:aws:iam::877653167825:role/dev-finance-rollup-role",
  "arn:aws:iam::343695380960:role/finance-rollup-role",
  "arn:aws:iam::343695380960:role/platform-tenants-role",
]

# On every AWS VAT invoice (bokföring, VAT deduction): registered in the
# management account, inherited by all member accounts.
company_tax = {
  vat_number      = "SE559594881001"
  legal_name      = "IT Hjälparna Nordic AB"
  address_line1   = "Vallmovägen 9"
  city            = "Finspång"
  state_or_region = "Östergötlands län"
  postal_code     = "61246"
}
