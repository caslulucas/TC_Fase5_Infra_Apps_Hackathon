output "vpc_id" {
  description = "ID of the SolidaryTech VPC."
  value       = aws_vpc.this.id
}

output "vpc_cidr" {
  description = "CIDR block of the VPC."
  value       = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  description = "IDs of public subnets."
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "IDs of private subnets."
  value       = aws_subnet.private[*].id
}

output "public_route_table_id" {
  description = "ID of the public route table."
  value       = aws_route_table.public.id
}

output "private_route_table_id" {
  description = "ID of the private route table."
  value       = aws_route_table.private.id
}

output "nat_gateway_id" {
  description = "ID of the NAT Gateway when enabled."
  value       = try(aws_nat_gateway.this[0].id, null)
}

output "vpc_endpoint_ids" {
  description = "IDs of interface VPC endpoints when enabled."

  value = {
    for service, endpoint in aws_vpc_endpoint.interface :
    service => endpoint.id
  }
}

output "s3_vpc_endpoint_id" {
  description = "ID of the S3 gateway endpoint when enabled."
  value       = try(aws_vpc_endpoint.s3[0].id, null)
}

output "vpc_endpoint_security_group_id" {
  description = "Security group used by interface VPC endpoints."
  value       = try(aws_security_group.vpc_endpoints[0].id, null)
}
