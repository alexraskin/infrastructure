# One disposable subnet needs only a fraction of the general VPC module.
resource "aws_vpc" "worker" {
  cidr_block = "10.82.0.0/24"
}

resource "aws_subnet" "worker" {
  vpc_id            = aws_vpc.worker.id
  cidr_block        = aws_vpc.worker.cidr_block
  availability_zone = sort(tolist(setintersection(data.aws_availability_zones.regional.names, data.aws_ec2_instance_type_offerings.gpu.locations)))[0]
}

resource "aws_internet_gateway" "worker" {
  vpc_id = aws_vpc.worker.id
}

resource "aws_route" "internet" {
  route_table_id         = aws_vpc.worker.main_route_table_id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.worker.id
}

resource "aws_security_group" "worker" {
  name        = local.name
  description = "Outbound only, Tailscale SSH via established connections"
  vpc_id      = aws_vpc.worker.id
}

resource "aws_vpc_security_group_egress_rule" "internet" {
  security_group_id = aws_security_group.worker.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}
