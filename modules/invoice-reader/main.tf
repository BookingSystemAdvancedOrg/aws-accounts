# Read-only role in the management account for the Booqy platform's
# finance-rollup Lambdas (dev and prod accounts). The management account
# receives every invoice of the Organization, its own included (for example
# the IAM Identity Center KMS key), so the AWS costs page lists them here.
# Only invoicing:ListInvoiceSummaries, which has no resource-level scoping
# (Resource "*" by AWS design). Nothing else in the account is readable.

data "aws_iam_policy_document" "trust" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "AWS"
      identifiers = var.trusted_role_arns
    }
  }
}

data "aws_iam_policy_document" "list_invoices" {
  statement {
    effect    = "Allow"
    actions   = ["invoicing:ListInvoiceSummaries"]
    resources = ["*"]
  }
}

resource "aws_iam_role" "this" {
  name                 = var.role_name
  description          = "Assumed by the Booqy finance-rollup Lambdas to list the Organization's AWS invoice summaries. Read only."
  assume_role_policy   = data.aws_iam_policy_document.trust.json
  max_session_duration = 3600
}

resource "aws_iam_role_policy" "list_invoices" {
  name   = "list-invoice-summaries"
  role   = aws_iam_role.this.id
  policy = data.aws_iam_policy_document.list_invoices.json
}
