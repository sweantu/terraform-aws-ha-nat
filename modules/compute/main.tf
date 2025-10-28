variable "instance_ami" { type = string }
variable "instance_type" { type = string }
variable "root_volume_size" { type = number }
variable "private_subnet_ids" { type = list(string) }
variable "vpc_id" { type = string }
variable "key_name" { type = string }
variable "private_sg_id" { type = string } # Private SG id for security group ingress reference (optional)


# optional key pair resource is left to user; assume provided key exists if create_key_pair true
# Launch one instance in each private subnet
resource "aws_instance" "app" {
  for_each = { for idx, id in var.private_subnet_ids : idx => id }

  ami                    = var.instance_ami
  instance_type          = var.instance_type
  subnet_id              = each.value
  vpc_security_group_ids = [var.private_sg_id]
  iam_instance_profile = "EC2SSMRole"

  root_block_device {
    volume_size = var.root_volume_size
    volume_type = "gp2"
  }

  key_name = var.key_name

  user_data = <<-EOF
              #!/bin/bash
              set -eux

              # Install SSM Agent
              apt update -y
              snap install amazon-ssm-agent --classic

              # Start SSM Agent
              systemctl enable snap.amazon-ssm-agent.amazon-ssm-agent.service
              systemctl start snap.amazon-ssm-agent.amazon-ssm-agent.service

              apt-get update -y
              apt-get install -y apache2
              echo "Hello from private subnet ${each.value}" > /var/www/html/index.html
              systemctl enable apache2
              systemctl start apache2
              EOF

  tags = {
    Name = "tf-app-${each.key}"
  }
}
