# --- 1. S3 BUCKET (THE DATA LAKE LANDING ZONE) ---
resource "aws_s3_bucket" "data_lake" {
  bucket        = "finstream-datalake-${random_string.suffix.result}" 
  force_destroy = true 
}

resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

# --- 2. IAM ROLES (PERMISSIONS) ---
resource "aws_iam_role" "dms_s3_role" {
  name = "dms-s3-access-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "dms.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy" "dms_s3_policy" {
  name = "dms-s3-policy"
  role = aws_iam_role.dms_s3_role.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = ["s3:PutObject", "s3:DeleteObject", "s3:ListBucket"]
      Resource = [
          "${aws_s3_bucket.data_lake.arn}",
          "${aws_s3_bucket.data_lake.arn}/*"
      ]
    }]
  })
}

# --- 3. MANDATORY DMS SERVICE ROLES (VPC & CLOUDWATCH) ---
resource "aws_iam_role" "dms_vpc_role" {
  name = "dms-vpc-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "dms.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "dms_vpc_role_attach" {
  role       = aws_iam_role.dms_vpc_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonDMSVPCManagementRole"
}

resource "aws_iam_role" "dms_cloudwatch_logs_role" {
  name = "dms-cloudwatch-logs-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "dms.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "dms_cloudwatch_logs_role_attach" {
  role       = aws_iam_role.dms_cloudwatch_logs_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonDMSCloudWatchLogsRole"
}

# --- 4. WAIT TIMER (Prevents IAM Race Conditions) ---
resource "time_sleep" "wait_for_iam" {
  depends_on = [
    aws_iam_role_policy_attachment.dms_vpc_role_attach,
    aws_iam_role_policy_attachment.dms_cloudwatch_logs_role_attach,
    aws_iam_role.dms_vpc_role,
    aws_iam_role.dms_cloudwatch_logs_role
  ]
  create_duration = "45s" 
}

# --- 5. DMS REPLICATION INSTANCE ---
resource "aws_dms_replication_instance" "dms_instance" {
  replication_instance_id    = "finstream-dms-core"
  replication_instance_class = "dms.t3.micro" 
  allocated_storage          = 20
  publicly_accessible        = true
  vpc_security_group_ids     = [aws_security_group.rds_sg.id]           
  
  depends_on = [
    time_sleep.wait_for_iam,       
    aws_iam_role_policy.dms_s3_policy
  ]
}

# --- 6. ENDPOINTS ---

    # SOURCE: Postgres RDS
    resource "aws_dms_endpoint" "source_postgres" {
    endpoint_id                 = "source-postgres"
    endpoint_type               = "source"
    engine_name                 = "postgres"
    username                    = "dbadmin"
    password                    = var.db_password
    server_name                 = replace(split(":", aws_db_instance.source_db.endpoint)[0], ":5432", "")
    port                        = 5432
    database_name               = "bank_ledger"
    ssl_mode                    = "require"
    }


# --- OUTPUT ---
output "s3_bucket_name" {
  value = aws_s3_bucket.data_lake.id
}