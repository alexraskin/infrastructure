data "aws_organizations_organization" "this" {}

resource "aws_organizations_organizational_unit" "workloads" {
  name      = "workloads"
  parent_id = data.aws_organizations_organization.this.roots[0].id
}

# One member account per app, so an app's resources, quotas and bill stay out of this one.
locals {
  workload_accounts = {
    baleh = { email_secret = "baleh_account_email", budget = 30 }
    netwx = { email_secret = "netwx_account_email", budget = 5 }
  }
}

resource "aws_organizations_account" "workload" {
  for_each = local.workload_accounts

  name              = each.key
  email             = module.secrets["global"].values[each.value.email_secret]
  parent_id         = aws_organizations_organizational_unit.workloads.id
  role_name         = "OrganizationAccountAccessRole"
  close_on_deletion = true # removing an entry closes the account (prevent_destroy first)

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [role_name]
  }
}

resource "aws_ssoadmin_account_assignment" "alex_admin_workload" {
  for_each = aws_organizations_account.workload

  provider           = aws.sso
  instance_arn       = local.sso_instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.admin.arn
  principal_type     = "USER"
  principal_id       = aws_identitystore_user.alex.user_id
  target_type        = "AWS_ACCOUNT"
  target_id          = each.value.id
}

resource "aws_budgets_budget" "workload" {
  for_each = aws_organizations_account.workload

  name         = "${each.key}-monthly-cost"
  budget_type  = "COST"
  limit_amount = tostring(local.workload_accounts[each.key].budget)
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  cost_filter {
    name   = "LinkedAccount"
    values = [each.value.id]
  }

  dynamic "notification" {
    for_each = ["ACTUAL", "FORECASTED"]
    content {
      notification_type          = notification.value
      comparison_operator        = "GREATER_THAN"
      threshold                  = 100
      threshold_type             = "PERCENTAGE"
      subscriber_email_addresses = [module.secrets["global"].values["budget_email"]]
    }
  }
}
