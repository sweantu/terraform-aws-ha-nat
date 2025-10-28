output "nat_eip_ids" {
  value = [for e in aws_eip.nat_eip : e.id]
}

output "nat_instance_ids" {
  value = [for i in aws_instance.nat : i.id]
}
