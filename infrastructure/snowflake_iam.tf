# --- SNOWFLAKE ACCESS ROLE ---
resource "aws_iam_role" "snowflake_role" {
  name = "finstream-snowflake-role"

  # Initial Trust Policy (We will update this with Snowflake's ID later)
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root" }
    }]
  })
}

# --- ALLOW ROLE TO READ S3 ---
resource "aws_iam_role_policy" "snowflake_s3_policy" {
  name = "snowflake-s3-access"
  role = aws_iam_role.snowflake_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = ["s3:GetObject", "s3:ListBucket"]
        Resource = [
            "${aws_s3_bucket.data_lake.arn}",      # The Bucket itself
            "${aws_s3_bucket.data_lake.arn}/*"    # All files inside
        ]
      }
    ]
  })
}

# --- HELPER TO GET ACCOUNT ID ---
data "aws_caller_identity" "current" {}

# --- OUTPUT THE ROLE ARN ---
output "snowflake_role_arn" {
  value = aws_iam_role.snowflake_role.arn
}