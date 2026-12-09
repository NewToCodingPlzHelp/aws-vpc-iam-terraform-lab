output "vpc_id" {
  value = aws_vpc.main.id
}

output "public_subnet_id" {
  value = aws_subnet.public_dmz.id
}

output "private_subnet_id" {
  value = aws_subnet.private_internal.id
}

output "web_security_group_id" {
  value = aws_security_group.web_sg.id
}

output "db_security_group_id" {
  value = aws_security_group.db_sg.id
}
output "s3_bucket_name" {
  value = aws_s3_bucket.app_data.id
}

output "app_role_arn" {
  value = aws_iam_role.app_role.arn
}

output "auditor_role_arn" {
  value = aws_iam_role.auditor_role.arn
}