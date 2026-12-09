# 1. Core S3 bucket for application files
resource "aws_s3_bucket" "app_data" {
  bucket = "secure-lab-app-data-bucket"

  tags = {
    Name        = "secure-lab-app-data-bucket"
    Environment = "Lab"
  }
}

# 2. Block all public access (stops accidental public bucket leaks)
resource "aws_s3_bucket_public_access_block" "app_data_block" {
  bucket = aws_s3_bucket.app_data.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# 3. Encrypt all stored files at rest by default
resource "aws_s3_bucket_server_side_encryption_configuration" "app_data_sse" {
  bucket = aws_s3_bucket.app_data.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# 4. Protect files against accidental overwrite or deletion
resource "aws_s3_bucket_versioning" "app_data_versioning" {
  bucket = aws_s3_bucket.app_data.id

  versioning_configuration {
    status = "Enabled"
  }
}