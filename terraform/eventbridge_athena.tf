# EventBridge Rule - triggers Athena Lambda after Glue job completes successfully
resource "aws_cloudwatch_event_rule" "glue_job_completion" {
  name        = "${var.project_name}-${var.environment}-glue-job-complete"
  description = "Triggers Athena Lambda when Glue ETL job completes successfully"
  event_pattern = jsonencode({
    "source": ["aws.glue"],
    "detail-type": ["Glue Job State Change"],
    "detail": {
      "jobName": [aws_glue_job.feedback_transformer.name],
      "state": ["SUCCEEDED"]
    }
  })
}

resource "aws_cloudwatch_event_target" "athena_lambda_target" {
  rule      = aws_cloudwatch_event_rule.glue_job_completion.name
  target_id = "AthenaQueryLambda"
  arn       = aws_lambda_function.athena_query_lambda.arn
}

# Permission for EventBridge to invoke Athena Lambda
resource "aws_lambda_permission" "allow_eventbridge_to_invoke_athena_lambda" {
  statement_id  = "AllowExecutionFromEventBridgeGlueComplete"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.athena_query_lambda.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.glue_job_completion.arn
}
