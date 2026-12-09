output "record_ids" {
  description = "Record key => Porkbun record id"
  value       = { for k, r in porkbun_dns_record.this : k => r.id }
}

output "url_forward_ids" {
  description = "Forward key => Porkbun URL forward id"
  value       = { for k, f in porkbun_url_forward.this : k => f.id }
}
