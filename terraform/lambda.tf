# Package the Lambda code into a zip file
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "../src/lambda_handler.py"
  output_path = "lambda_handler.zip"
}

# Lambda Function Resource
resource "aws_lambda_function" "orchestrator" {
  function_name = "${var.project_name}-${var.dataset_name}-${var.environment}-orchestrator-lambda"
  filename      = data.archive_file.lambda_zip.output_path
  role          = aws_iam_role.lambda_role.arn
  handler       = "lambda_handler.lambda_handler"
  runtime = "python3.11"
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256

 environment {
  variables = {
    GLUE_JOB_NAME     = aws_glue_job.feedback_transformer.name
    DATABASE_NAME     = aws_glue_catalog_database.feedback_db.name
    TABLE_NAME        = aws_s3_bucket.raw_data.id
    PROCESSED_S3_PATH = "s3://${aws_s3_bucket.processed_data.bucket}/"
    RAW_S3_PATH       = "s3://${aws_s3_bucket.raw_data.bucket}/"
  }
}

}

# CloudWatch Event Rule to trigger Lambda daily
resource "aws_cloudwatch_event_rule" "daily_trigger" {
  name                = "${var.project_name}-${var.environment}-daily-trigger-rule"
 schedule_expression = "cron(0 23 ? * 1 *)" # Every Sunday at 23:00 UTC

}

resource "aws_cloudwatch_event_target" "lambda_target" {
  rule = aws_cloudwatch_event_rule.daily_trigger.name
  arn  = aws_lambda_function.orchestrator.arn
}

resource "aws_lambda_permission" "allow_cloudwatch" {
  statement_id  = "AllowExecutionFromCloudWatch"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.orchestrator.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.daily_trigger.arn
}
