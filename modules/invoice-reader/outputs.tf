output "role_arn" {
  description = "ARN of the invoice reader role (aws_invoice_role_arn in the infrastructure repo's dev.tfvars and prod.tfvars)."
  value       = aws_iam_role.this.arn
}
