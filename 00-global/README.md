# 00-global

The AWS roles GitHub Actions assumes over OIDC to reach Terraform state, one
per GitHub environment, each limited to its own state object (plus the Proxmox
root's, read through `terraform_remote_state`).

State for every root lives in the `alexraskin-tfstate` S3 bucket (us-east-1)
under `infrastructure/<root>/terraform.tfstate`, locked with S3's native
lockfile. The bucket was made by hand and isn't managed here. The account's
GitHub OIDC provider (one per URL) is managed here; other repos' deploy roles
read it as a data source.

Member accounts (`organization.tf`): one per app under the `workloads` OU, each with an
SSO admin assignment and its own budget. The root email of each is an SSM parameter in
`global/`. Removing an entry closes the account (lift `prevent_destroy` first). Apps keep
their state in their own account.

`mise run global:roles` prints the `AWS_ROLE_ARN` each environment wants.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.12 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 6 |
| <a name="requirement_porkbun"></a> [porkbun](#requirement\_porkbun) | ~> 0.4 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_aws"></a> [aws](#provider\_aws) | 6.74.0 |
| <a name="provider_aws.sso"></a> [aws.sso](#provider\_aws.sso) | 6.74.0 |

## Modules

| Name | Source | Version |
|------|--------|---------|
| <a name="module_ci_role"></a> [ci\_role](#module\_ci\_role) | ../modules/github-oidc-role | n/a |
| <a name="module_cloudtrail"></a> [cloudtrail](#module\_cloudtrail) | ../modules/cloudtrail | n/a |
| <a name="module_dns"></a> [dns](#module\_dns) | ../modules/route53-records | n/a |
| <a name="module_porkbun"></a> [porkbun](#module\_porkbun) | ../modules/porkbun-domain | n/a |
| <a name="module_secrets"></a> [secrets](#module\_secrets) | ../modules/ssm-params | n/a |

## Resources

| Name | Type |
|------|------|
| [aws_accessanalyzer_analyzer.account](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/accessanalyzer_analyzer) | resource |
| [aws_account_alternate_contact.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/account_alternate_contact) | resource |
| [aws_budgets_budget.monthly](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/budgets_budget) | resource |
| [aws_budgets_budget.workload](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/budgets_budget) | resource |
| [aws_ce_anomaly_monitor.services](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ce_anomaly_monitor) | resource |
| [aws_ce_anomaly_subscription.daily](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ce_anomaly_subscription) | resource |
| [aws_ebs_encryption_by_default.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ebs_encryption_by_default) | resource |
| [aws_iam_openid_connect_provider.github](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_openid_connect_provider) | resource |
| [aws_identitystore_group.admin](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/identitystore_group) | resource |
| [aws_identitystore_group_membership.alex_admin](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/identitystore_group_membership) | resource |
| [aws_identitystore_user.alex](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/identitystore_user) | resource |
| [aws_organizations_account.workload](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/organizations_account) | resource |
| [aws_organizations_organizational_unit.workloads](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/organizations_organizational_unit) | resource |
| [aws_route53_zone.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_zone) | resource |
| [aws_route53domains_registered_domain.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53domains_registered_domain) | resource |
| [aws_s3_account_public_access_block.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_account_public_access_block) | resource |
| [aws_s3_bucket.state](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket) | resource |
| [aws_s3_bucket_ownership_controls.state](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_ownership_controls) | resource |
| [aws_s3_bucket_public_access_block.state](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_public_access_block) | resource |
| [aws_s3_bucket_server_side_encryption_configuration.state](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_server_side_encryption_configuration) | resource |
| [aws_s3_bucket_versioning.state](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_versioning) | resource |
| [aws_ssoadmin_account_assignment.alex_admin](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ssoadmin_account_assignment) | resource |
| [aws_ssoadmin_account_assignment.alex_admin_workload](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ssoadmin_account_assignment) | resource |
| [aws_ssoadmin_managed_policy_attachment.admin](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ssoadmin_managed_policy_attachment) | resource |
| [aws_ssoadmin_permission_set.admin](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ssoadmin_permission_set) | resource |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_organizations_organization.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/organizations_organization) | data source |
| [aws_ssm_parameter.porkbun](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/ssm_parameter) | data source |
| [aws_ssoadmin_instances.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/ssoadmin_instances) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_dnssec_publish_ds"></a> [dnssec\_publish\_ds](#input\_dnssec\_publish\_ds) | Publish the DS record at the registry (modules/route53-records). Only after the zone has been signed for 48h. | `bool` | `true` | no |
| <a name="input_domain"></a> [domain](#input\_domain) | The hosted zone this root owns | `string` | `"alexraskin.com"` | no |
| <a name="input_porkbun_domain"></a> [porkbun\_domain](#input\_porkbun\_domain) | Domain registered and served at Porkbun (modules/porkbun-domain) | `string` | `"raskin.de"` | no |
| <a name="input_region"></a> [region](#input\_region) | Region the state bucket lives in | `string` | `"us-east-1"` | no |
| <a name="input_repository"></a> [repository](#input\_repository) | GitHub repository whose workflows assume the CI roles | `string` | `"alexraskin/infrastructure"` | no |
| <a name="input_state_bucket"></a> [state\_bucket](#input\_state\_bucket) | S3 bucket holding every root's state, under infrastructure/ | `string` | `"alexraskin-tfstate"` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_ci_role_arns"></a> [ci\_role\_arns](#output\_ci\_role\_arns) | AWS\_ROLE\_ARN for each GitHub environment |
| <a name="output_dnssec_ds_record"></a> [dnssec\_ds\_record](#output\_dnssec\_ds\_record) | The DS record the registry should carry once dnssec\_publish\_ds is on |
| <a name="output_name_servers"></a> [name\_servers](#output\_name\_servers) | Set these at the registrar to cut the domain over to Route 53 |
| <a name="output_workload_account_ids"></a> [workload\_account\_ids](#output\_workload\_account\_ids) | Member account id per app, for its AWS profile |
<!-- END_TF_DOCS -->
