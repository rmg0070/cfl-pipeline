variable "aws_region" {
  description = "The AWS region to deploy resources in."
  type        = string
  default     = "us-east-2" # Change to your preferred region
}

variable "project_name" {
  description = "The name of the project."
  type        = string
  default     = "cfl"
}

variable "environment" {
  description = "The deployment environment (e.g., dev, prod)."
  type        = string
  default     = "dev"
}

variable "dataset_name" {
  description = "The name of the dataset being processed."
  type        = string
  default     = "feedback"
}
