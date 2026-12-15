output "connect" {
  value = "ssh ubuntu@gpu-worker"
}

output "instance_id" {
  description = "Session Manager target for the GPU worker."
  value       = aws_instance.worker.id
}
