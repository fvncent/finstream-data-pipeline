
variable "db_password" {
  description = "Password for the RDS instance"
  type        = string
  sensitive   = true 
}

variable "snowflake_password" {
  description = "Password for Snowflake user"
  type        = string
  sensitive   = true
}

variable "aws_account_id" {
  description = "Your AWS Account ID for ARNs"
  type        = string
}