# Upload the Glue script to the raw S3 bucket
resource "aws_s3_object" "glue_script" {
  bucket = aws_s3_bucket.raw_data.id
  key    = "scripts/cfl_feedback_transform.py"
  source = "../src/cfl_feedback_transform.py"
  etag   = filemd5("../src/cfl_feedback_transform.py")
}

# Glue Data Catalog Database
resource "aws_glue_catalog_database" "feedback_db" {
  name = "${var.project_name}_${var.dataset_name}_${var.environment}_db"
}

# Glue Crawler for Raw Data
resource "aws_glue_crawler" "raw_data_crawler" {
  name          = "${var.project_name}-${var.dataset_name}-${var.environment}-raw-crawler"
  database_name = aws_glue_catalog_database.feedback_db.name
  role          = aws_iam_role.glue_role.arn

  s3_target {
    path = "s3://${aws_s3_bucket.raw_data.bucket}/"
  }
}

# Glue ETL Job
resource "aws_glue_job" "feedback_transformer" {
  name         = "${var.project_name}-${var.dataset_name}-${var.environment}-transform-job"
  role_arn     = aws_iam_role.glue_role.arn
  glue_version = "4.0"

  command {
    script_location = "s3://${aws_s3_object.glue_script.bucket}/${aws_s3_object.glue_script.key}"
    python_version  = "3"
  }
}
