# Package the Athena Lambda code
data "archive_file" "athena_lambda_zip" {
  type        = "zip"
  source_file = "../src/athena_query_handler.py"
  output_path = "athena_query_handler.zip"
}

# Lambda Function for running Athena queries
resource "aws_lambda_function" "athena_query_lambda" {
  function_name    = "${var.project_name}-${var.environment}-athena-query-runner"
  filename         = data.archive_file.athena_lambda_zip.output_path
  role             = aws_iam_role.lambda_athena_role.arn
  handler          = "athena_query_handler.lambda_handler"
  runtime          = "python3.11"
  timeout          = 300
  source_code_hash = data.archive_file.athena_lambda_zip.output_base64sha256

  environment {
    variables = {
      ATHENA_DATABASE                 = aws_glue_catalog_database.processed_db.name
      ATHENA_OUTPUT_S3                 = "s3://${aws_s3_bucket.athena_results.bucket}/weekly_reports/"
      NAMED_QUERY_AVG_RATING_ID        = aws_athena_named_query.avg_rating_by_category.id
      NAMED_QUERY_NEGATIVE_PRODUCTS_ID = aws_athena_named_query.top_negative_products.id
      NAMED_QUERY_REGION_COMPLAINTS_ID = aws_athena_named_query.region_complaints.id
    }
  }
}
