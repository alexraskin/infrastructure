output "ci_role_arns" {
  description = "AWS_ROLE_ARN for each GitHub environment"
  value       = { for k, m in module.ci_role : k => m.role_arn }
}

output "name_servers" {
  description = "Set these at the registrar to cut the domain over to Route 53"
  value       = aws_route53_zone.this.name_servers
}

output "dnssec_ds_record" {
  description = "The DS record the registry should carry once dnssec_publish_ds is on"
  value       = module.dns.ds_record
}

output "workload_account_ids" {
  description = "Member account id per app, for its AWS profile"
  value       = { for k, a in aws_organizations_account.workload : k => a.id }
}
