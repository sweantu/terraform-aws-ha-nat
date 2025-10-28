output "instance_ids" {
  value = [for i in aws_instance.app : i.id]
}

output "instance_private_ips" {
  value = [for i in aws_instance.app : i.private_ip]
}
