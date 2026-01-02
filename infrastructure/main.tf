terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0" # Forces version 5.x
    }
    time = {
      source = "hashicorp/time"
      version = "~> 0.9"
    }
  }
}

provider "aws" {
  region = "ap-southeast-1"  # Change if you prefer another region
}

# 1. Get Default VPC (Networking)
# We use the default VPC to keep networking simple for now
data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

# 2. Security Group (The Firewall)
# ALLOWS: Your IP address to connect to Postgres (port 5432)
resource "aws_security_group" "rds_sg" {
  name        = "finstream_rds_sg"
  description = "Allow Postgres access"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] 
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# 3. The Database Instance (RDS)
resource "aws_db_instance" "source_db" {
  identifier             = "finstream-source-db"
  engine                 = "postgres"
  engine_version         = "17"
  instance_class         = "db.t3.micro" # Free tier eligible
  allocated_storage      = 20            # Free tier eligible (up to 20GB)
  storage_type           = "gp2"
  username               = "dbadmin"
  password               = var.db_password
  db_name                = "bank_ledger"
  publicly_accessible    = true          # Necessary for your local Python script to write to it
  skip_final_snapshot    = true          # Deletes faster when you destroy infra
  vpc_security_group_ids = [aws_security_group.rds_sg.id]
}

# 4. Output the Connection Endpoint
output "db_endpoint" {
  value = aws_db_instance.source_db.endpoint
}