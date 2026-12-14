# aws-accounts

Automates customer AWS account vending under the `workloads` OU.

Adding a customer to `customers.tfvars` produces:

- 1 OU under `workloads/` (`ou-oti7-vk4layff`) named after the customer
- 2 member accounts in that OU: `<customer>-dev`, `<customer>-prod`
- 1 IAM Identity Center group per role per customer: `<customer>-admin`,
  `<customer>-developer`, each assigned (via AWS-managed permission sets)
  `AdministratorAccess` / `PowerUserAccess` in **both** the dev and production
  accounts
- 1 Identity Center user per entry in `customer_users`, added to the
  matching group by username prefix (`a-` -> admin, `d-` -> developer)
- `billing_readers` (usernames already in `customer_users`): the
  `BillingReadOnly` permission set (`AWSBillingReadOnlyAccess` plus invoice
  PDFs) in the management account, where the organization's bills and
  invoices are. Read only
- 1 GitHub OIDC provider + `AdministratorAccess` IAM role
  (`github-actions-deploy`) in **each** of the dev/production accounts, trusting
  only one repo (`deploy_repo`, default `infrastructure`):
  `repo:BookingSystemAdvancedOrg@307760488/<repo>@*:*`. Every other repo in the
  org, including the customer `site-*` repos, is refused
- In Booqy's own accounts (customer `test`), the platform deploy roles
  `dev-infra-oidc-role` / `prod-infra-oidc-role` (`account-baseline/platform-roles.tf`),
  imported as they were and locked to the `infrastructure` repo. They live here
  because the infrastructure pipeline signs in with them and must not manage
  its own trust
- 1 IAM role `booqy-invoice-reader` in the management account
  (`modules/invoice-reader`): only `invoicing:ListInvoiceSummaries` and
  `invoicing:GetInvoicePDF`, assumable only by the finance-rollup roles in
  Booqy's dev and production accounts and prod's console Lambda
  (`invoice_reader_trusted_role_arns`), so the console's AWS costs page sees
  every invoice of the Organization, the management account's own included,
  and prod saves each invoice PDF to Google Drive
- The company's tax registration (`modules/tax-settings`, `company_tax`):
  name, address and VAT number in the management account with tax
  inheritance on, so every AWS VAT invoice of the Organization names the
  company (the Tax Settings API through the AWS CLI in the reviewed apply:
  the AWS provider has no resource for it)

## Why two Terraform roots

`organizations` + `identity-center` are management-account-only resources -
Organizations and IAM Identity Center are always managed from the account
where they're enabled, regardless of which account they target. They live in
the repo root and share one state file.

The GitHub OIDC provider and IAM role, however, are IAM resources that must
physically exist **inside each member account**. Terraform provider blocks
cannot be generated dynamically per for_each item, so this can't be one
`terraform apply`. Instead `account-baseline/` is a second, tiny root module
applied **once per account** (its own state file, keyed by
`customers/<customer>/<env>/account-baseline.tfstate`), with its AWS provider
assuming `OrganizationAccountAccessRole` into whichever `target_account_id`
you pass in. `.github/workflows/cicd.yml` drives this automatically: stage 1
applies the root module and emits an `account_matrix` output, stage 2 fans
that out into one job per account.

## Layout

```
config.tf, variables.tf, main.tf, outputs.tf   # root: organizations + identity-center
customers.tfvars                                # the only file you edit day-to-day
modules/organizations/                          # OUs + accounts
modules/identity-center/                        # groups, users, permission sets, assignments
modules/github-oidc/                             # OIDC provider + deploy role (single account)
modules/invoice-reader/                          # management-account invoice list role for finance-rollup
account-baseline/                                # per-account root that calls modules/github-oidc
```

## One-time bootstrap (do this before the pipeline can run)

1. Create (or reuse) an S3 bucket in the management account for Terraform
   state -- bucket name is hardcoded in `config.tf` /
   `account-baseline/config.tf` (`388343452097-tfstate-bucket`), so nothing
   to set as a repo variable for this. Locking is native S3 conditional-write
   locking (`use_lockfile = true`, requires Terraform >=1.11 -- this repo
   pins `TF_VERSION` well above that in `cicd.yml`); no DynamoDB table.
2. Create a GitHub OIDC provider + deploy role **in the management account**
   by hand (bootstrap chicken-and-egg - this repo's own pipeline can't
   provision its own credentials). Set its ARN as the `MANAGEMENT_DEPLOY_ROLE_ARN`
   repo variable. Scope its trust policy to this repo only:
   `repo:BookingSystemAdvancedOrg@307760488/aws-accounts@*:*` (never `.../*`: the
   org also holds customer `site-*` repos, and this role controls the whole org).
3. Local plans: `terraform init` at the repo root needs no flags (backend is
   fully hardcoded). In `account-baseline/`, `key` still can't be hardcoded
   (it varies per customer/env), so run:
   `terraform init -backend-config="key=customers/<customer>/<env>/account-baseline.tfstate"`

## Adding a customer

1. Add the customer name to `customers` in `customers.tfvars`.
2. Add its users to `customer_users` (usernames prefixed `a-` or `d-`).
3. Open a PR - CI plans the org/identity-center stage. Merge to `main` to
   apply it and fan out `account-baseline` into the two new accounts.

## Notes / things to revisit as this scales

- The GitHub deploy role gets `AdministratorAccess`, per the requirement -
  it's the broadest possible grant to a CI role. Worth narrowing to a
  deploy-scoped policy once each customer's actual IaC footprint is known.
- Deploy role trust is one repo, never the whole org: the org holds customer
  `site-*` repos that outside developers may push to, and an org-wide trust
  would hand them `AdministratorAccess`. The org issues ID-style subjects
  (`repo:<org>@<org id>/<repo>@<repo id>:...`); a repo switched back to the
  old `repo:<org>/<repo>` format matches nothing, so it fails closed.
  `allowed_ref` (module variable, defaults to `*`) can narrow it further by
  branch or tag.
- `aws_organizations_account` has `prevent_destroy = true` - removing a
  customer from `customers.tfvars` will NOT delete its accounts; that has to
  be a deliberate, separate action (AWS account deletion is effectively
  irreversible).
- Permission sets (`AdministratorAccess` / `PowerUserAccess`) are created
  once and shared across all customers; only the group -> account assignment
  is per customer, so there's no permission-set sprawl as customers grow.
- `booqy-invoice-reader` is the first IAM role this root module creates in
  the management account itself. The management deploy role (made by hand,
  see bootstrap step 2, its policy is not in this repo) must allow
  `iam:CreateRole`, `iam:GetRole`, `iam:UpdateRole`, `iam:UpdateAssumeRolePolicy`,
  `iam:TagRole`, `iam:PutRolePolicy`, `iam:GetRolePolicy`, `iam:ListRolePolicies`,
  `iam:ListAttachedRolePolicies`, `iam:ListInstanceProfilesForRole`,
  `iam:DeleteRolePolicy` and `iam:DeleteRole` on that role, or the apply fails.
  Its trusted roles must exist before the apply (IAM rejects unknown
  principals); if one is recreated, re-apply so the trust follows the new role.
