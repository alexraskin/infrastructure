resource "aws_instance" "worker" {
  ami                         = nonsensitive(data.aws_ssm_parameter.dlami.value)
  instance_type               = "g6.xlarge"
  subnet_id                   = aws_subnet.worker.id
  associate_public_ip_address = true
  vpc_security_group_ids      = [aws_security_group.worker.id]
  iam_instance_profile        = aws_iam_instance_profile.worker.name
  user_data                   = templatefile("${path.module}/bootstrap.sh.tftpl", { key_path = local.key_path })
  user_data_replace_on_change = true

  metadata_options {
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  root_block_device {
    encrypted             = true
    volume_type           = "gp3"
    delete_on_termination = true
  }

  ebs_block_device {
    device_name           = "/dev/sdf"
    volume_type           = "gp3"
    volume_size           = 120
    encrypted             = true
    delete_on_termination = true
  }

  depends_on = [aws_route.internet, aws_vpc_security_group_egress_rule.internet, aws_iam_role_policy.enroll, aws_iam_role_policy.session]
}
