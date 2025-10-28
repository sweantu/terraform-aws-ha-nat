variable "instance_ami" { type = string }
variable "nat_instance_type" { type = string }
variable "root_volume_size" { type = number }
variable "vpc_id" { type = string }
variable "key_name" { type = string }
variable "public_subnet_ids" { type = list(string) }      # in same order as azs in root
variable "private_route_table_map" { type = map(string) } # az -> route_table_id
variable "azs" { type = list(string) }
variable "nat_sg_id" { type = string } # Nat SG id for security group ingress reference (optional)

# create one EIP per AZ for the self-managed NAT instances
resource "aws_eip" "nat_eip" {
  for_each = { for idx, az in var.azs : az => az }
  domain   = "vpc"
  tags     = { Name = "tf-nat-eip-${each.key}" }
}

resource "aws_instance" "nat" {
  for_each = { for idx, az in var.azs : az => var.public_subnet_ids[idx] }

  ami                    = var.instance_ami
  instance_type          = var.nat_instance_type
  subnet_id              = each.value
  vpc_security_group_ids = [var.nat_sg_id]
  source_dest_check      = false

  root_block_device {
    volume_size = var.root_volume_size
    volume_type = "gp2"
  }

  key_name = var.key_name

  user_data = <<-EOF
              #!/bin/bash
              set -eux

              # Enable IP forwarding permanently
              echo "net.ipv4.ip_forward = 1" > /etc/sysctl.d/99-nat.conf
              sysctl -p /etc/sysctl.d/99-nat.conf

              # Install NAT tools
              apt update -y
              DEBIAN_FRONTEND=noninteractive apt install -y iptables-persistent net-tools

              # Detect network interface (ens5 or eth0)
              NIC=$(ip -4 route list default | awk '{print $5}')
              echo "Using network interface: $NIC"

              # Clear existing NAT rules
              iptables -t nat -F
              iptables -F

              # NAT outgoing traffic
              iptables -t nat -A POSTROUTING -o $NIC -j MASQUERADE
              iptables -A FORWARD -i $NIC -o $NIC -m state --state RELATED,ESTABLISHED -j ACCEPT
              iptables -A FORWARD -j ACCEPT

              # Persist NAT rules
              netfilter-persistent save
              netfilter-persistent reload
              EOF

  tags = {
    Name = "tf-nat-${each.key}"
  }
}

resource "aws_eip_association" "nat" {
  for_each = aws_instance.nat

  allocation_id = aws_eip.nat_eip[each.key].id
  instance_id   = each.value.id
}

# create route in each AZ's private route table pointing to the NAT in same AZ
resource "aws_route" "private_to_nat" {
  for_each = { for az in var.azs : az => az }

  route_table_id         = lookup(var.private_route_table_map, each.key)
  destination_cidr_block = "0.0.0.0/0"
  network_interface_id   = aws_instance.nat[each.key].primary_network_interface_id
  depends_on             = [aws_eip_association.nat]
}
