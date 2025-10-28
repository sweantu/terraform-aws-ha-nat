output "vpc_id" {
  value = aws_vpc.this.id
}

output "public_subnet_ids" {
  value = [for s in aws_subnet.public : s.id]
}

output "private_subnet_ids" {
  value = [for s in aws_subnet.private : s.id]
}

# map AZ -> private route table id (used by nat module)
output "private_route_table_map" {
  value = { for k, v in aws_route_table.private : k => v.id }
}

output "private_subnet_cidrs" {
  value = [for s in aws_subnet.private : s.cidr_block]
}
