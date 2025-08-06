# Upload the Glue ETL script to S3 (scripts folder in processed bucket for better separation)
resource "aws_s3_object" "glue_script" {
  bucket = aws_s3_bucket.processed_data.id
  key    = "scripts/cfl_feedback_transform.py"
  source = "../src/cfl_feedback_transform.py"
  etag   = filemd5("../src/cfl_feedback_transform.py")
}

# Glue Data Catalog Database for processed data
resource "aws_glue_catalog_database" "feedback_db" {
  name = "${var.project_name}_${var.dataset_name}_${var.environment}_db"
}

# (Optional) Glue Crawler for processed data to keep Athena table partitions updated
resource "aws_glue_crawler" "processed_data_crawler" {
  name          = "${var.project_name}-${var.dataset_name}-${var.environment}-processed-crawler"
  database_name = aws_glue_catalog_database.feedback_db.name
  role          = aws_iam_role.glue_role.arn

  s3_target {
    path = "s3://${aws_s3_bucket.processed_data.bucket}/"
  }

  schedule = "cron(0 1 ? * SUN *)" # optional: run every Sunday at 1AM UTC
}

# Glue ETL Job for weekly batch processing
resource "aws_glue_job" "feedback_transformer" {
  name         = "${var.project_name}-${var.dataset_name}-${var.environment}-transform-job"
  role_arn     = aws_iam_role.glue_role.arn
  glue_version = "4.0"
  number_of_workers = 2
  worker_type       = "G.1X"

  command {
    script_location = "s3://${aws_s3_object.glue_script.bucket}/${aws_s3_object.glue_script.key}"
    python_version  = "3"
  }

  default_arguments = {
    "--RAW_S3_PATH"       = "s3://${aws_s3_bucket.raw_data.bucket}/"
    "--PROCESSED_S3_PATH" = "s3://${aws_s3_bucket.processed_data.bucket}/"
    "--YEAR"              = "" # Lambda will fill at runtime
    "--MONTH"             = "" # Lambda will fill at runtime
    "--WEEK"              = "" # Lambda will fill at runtime
    "--START_DATE"        = "" # Lambda will fill at runtime
    "--END_DATE"          = "" # Lambda will fill at runtime
    "--job-language"      = "python"
    "--enable-metrics"    = ""
    "--TempDir"           = "s3://${aws_s3_bucket.processed_data.bucket}/tmp/"
  }
}
