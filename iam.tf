# ==========================================
# Role 1: Locked-Down Application Role
# ==========================================
resource "aws_iam_role" "app_role" {
  name        = "app-s3-access-role"
  description = "Allows app servers to list, read, and upload ONLY in the app-data bucket"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_policy" "app_s3_policy" {
  name        = "app-s3-least-privilege-policy"
  description = "Scoped S3 read/write without delete permissions"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "AllowListSingleBucket"
        Effect   = "Allow"
        Action   = ["s3:ListBucket"]
        Resource = aws_s3_bucket.app_data.arn
      },
      {
        Sid      = "AllowReadWriteObjectsOnly"
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject"]
        Resource = "${aws_s3_bucket.app_data.arn}/*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "app_attach" {
  role       = aws_iam_role.app_role.name
  policy_arn = aws_iam_policy.app_s3_policy.arn
}

# ==========================================
# Role 2: Read-Only Security Auditor Role
# ==========================================
resource "aws_iam_role" "auditor_role" {
  name        = "security-auditor-role"
  description = "Read-only metadata inspection across VPC, S3 security configs, and IAM"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::000000000000:root"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_policy" "auditor_policy" {
  name        = "security-auditor-readonly-policy"
  description = "Inspect security settings without reading S3 file contents or making changes"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ReadOnlySecurityMetadata"
        Effect = "Allow"
        Action = [
          "ec2:Describe*",
          "s3:ListAllMyBuckets",
          "s3:GetBucketPublicAccessBlock",
          "s3:GetEncryptionConfiguration",
          "s3:GetBucketVersioning",
          "iam:List*",
          "iam:Get*"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "auditor_attach" {
  role       = aws_iam_role.auditor_role.name
  policy_arn = aws_iam_policy.auditor_policy.arn
}