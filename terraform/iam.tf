########################################
# IAM Role for AWS Glue
########################################
resource "aws_iam_role" "glue_role" {
  name = "${var.project_name}-${var.environment}-GlueServiceRole"
  assume_role_policy = jsonencode({
    Version   = "2012-10-17",
    Statement = [{
      Action    = "sts:AssumeRole",
      Effect    = "Allow",
      Principal = { Service = "glue.amazonaws.com" }
    }]
  })
}

# Glue S3 + Athena Access Policy
resource "aws_iam_policy" "glue_s3_policy" {
  name = "${var.project_name}-${var.environment}-GlueS3AthenaAccessPolicy"
  policy = jsonencode({
    Version   = "2012-10-17",
    Statement = [
      # S3 access for raw, processed, and athena results
      {
        Effect   = "Allow",
        Action   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"],
        Resource = [
          "${aws_s3_bucket.raw_data.arn}/*",
          "${aws_s3_bucket.processed_data.arn}/*",
          "${aws_s3_bucket.athena_results.arn}/*"
        ]
      },
      {
        Effect   = "Allow",
        Action   = "s3:ListBucket",
        Resource = [
          aws_s3_bucket.raw_data.arn,
          aws_s3_bucket.processed_data.arn,
          aws_s3_bucket.athena_results.arn
        ]
      },
      # Athena access (if Glue needs to query Athena directly)
      {
        Effect   = "Allow",
        Action   = [
          "athena:StartQueryExecution",
          "athena:GetQueryExecution",
          "athena:GetQueryResults"
        ],
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "glue_s3_attach" {
  role       = aws_iam_role.glue_role.name
  policy_arn = aws_iam_policy.glue_s3_policy.arn
}

resource "aws_iam_role_policy_attachment" "glue_service_attach" {
  role       = aws_iam_role.glue_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSGlueServiceRole"
}

########################################
# IAM Role for Orchestrator Lambda (Triggers Glue Job)
########################################
resource "aws_iam_role" "lambda_role" {
  name = "${var.project_name}-${var.environment}-LambdaOrchestratorRole"
  assume_role_policy = jsonencode({
    Version   = "2012-10-17",
    Statement = [{
      Action    = "sts:AssumeRole",
      Effect    = "Allow",
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
}

# Lambda Glue + Athena + S3 Access Policy
resource "aws_iam_policy" "lambda_policy" {
  name = "${var.project_name}-${var.environment}-LambdaGlueAthenaS3Policy"
  policy = jsonencode({
    Version   = "2012-10-17",
    Statement = [
      # Start Glue Job
      {
        Effect   = "Allow",
        Action   = "glue:StartJobRun",
        Resource = aws_glue_job.feedback_transformer.arn
      },
      # S3 access for processed/athena results
      {
        Effect   = "Allow",
        Action   = ["s3:GetObject", "s3:PutObject", "s3:ListBucket"],
        Resource = [
          "${aws_s3_bucket.processed_data.arn}",
          "${aws_s3_bucket.processed_data.arn}/*",
          "${aws_s3_bucket.athena_results.arn}",
          "${aws_s3_bucket.athena_results.arn}/*"
        ]
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "lambda_glue_attach" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = aws_iam_policy.lambda_policy.arn
}

resource "aws_iam_role_policy_attachment" "lambda_basic_execution" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

########################################
# IAM Role for Athena Query Lambda
########################################
resource "aws_iam_role" "lambda_athena_role" {
  name = "${var.project_name}-${var.environment}-LambdaAthenaQueryRole"
  assume_role_policy = jsonencode({
    Version   = "2012-10-17",
    Statement = [{
      Effect    = "Allow",
      Action    = "sts:AssumeRole",
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
}


resource "aws_iam_policy" "lambda_athena_policy" {
  name = "${var.project_name}-${var.environment}-LambdaAthenaAccessPolicy"
  policy = jsonencode({
    Version   = "2012-10-17",
    Statement = [
      # Athena Query Execution
      {
        Effect   = "Allow",
        Action   = [
          "athena:StartQueryExecution",
          "athena:GetQueryExecution",
          "athena:GetQueryResults",
          "athena:GetNamedQuery"
        ],
        Resource = "*"
      },
      # Glue Data Catalog access for Athena
      {
        Effect   = "Allow",
        Action   = [
          "glue:GetDatabase",
          "glue:GetDatabases",
          "glue:GetTable",
          "glue:GetTables",
          "glue:GetPartition",
          "glue:GetPartitions"
        ],
        Resource = "*"
      },
      # S3 access for Athena results
      {
        Effect   = "Allow",
        Action   = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:ListBucket",
          "s3:GetBucketLocation"
        ],
        Resource = [
          "${aws_s3_bucket.athena_results.arn}",
          "${aws_s3_bucket.athena_results.arn}/*"
        ]
      }
    ]
  })
}


resource "aws_iam_role_policy_attachment" "lambda_athena_basic_exec" {
  role       = aws_iam_role.lambda_athena_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_iam_role_policy_attachment" "lambda_athena_policy_attach" {
  role       = aws_iam_role.lambda_athena_role.name
  policy_arn = aws_iam_policy.lambda_athena_policy.arn
}
