########################################
# Athena Workgroup
########################################
resource "aws_athena_workgroup" "weekly_reports" {
  name = "${var.project_name}_${var.environment}_weekly_reports"

  configuration {
    enforce_workgroup_configuration    = true
    publish_cloudwatch_metrics_enabled = true

    result_configuration {
      output_location = "s3://${aws_s3_bucket.athena_results.bucket}/weekly_reports/"
    }
  }
}

########################################
# Glue Data Catalog Database for Athena
########################################
resource "aws_glue_catalog_database" "processed_db" {
  name = "${var.project_name}_${var.dataset_name}_${var.environment}_processed_db"
}

########################################
# Glue Table for Processed Data
########################################
resource "aws_glue_catalog_table" "processed_feedback" {
  name          = "feedback_processed"
  database_name = aws_glue_catalog_database.processed_db.name
  table_type    = "EXTERNAL_TABLE"

  parameters = {
    classification = "parquet"
    EXTERNAL       = "TRUE"
  }

  storage_descriptor {
    location      = "s3://${aws_s3_bucket.processed_data.bucket}/"
    input_format  = "org.apache.hadoop.hive.ql.io.parquet.MapredParquetInputFormat"
    output_format = "org.apache.hadoop.hive.ql.io.parquet.MapredParquetOutputFormat"

    ser_de_info {
      name                  = "parquet"
      serialization_library = "org.apache.hadoop.hive.ql.io.parquet.serde.ParquetHiveSerDe"
    }

    # Columns
    columns {
      name = "feedback_id"
      type = "string"
    }
    columns {
      name = "customer_id"
      type = "string"
    }
    columns {
      name = "product_id"
      type = "string"
    }
    columns {
      name = "product_category"
      type = "string"
    }
    columns {
      name = "brand"
      type = "string"
    }
    columns {
      name = "rating"
      type = "int"
    }
    columns {
      name = "feedback_text"
      type = "string"
    }
    columns {
      name = "sentiment_score"
      type = "float"
    }
    columns {
      name = "feedback_date"
      type = "date"
    }
    columns {
      name = "region"
      type = "string"
    }
    columns {
      name = "source"
      type = "string"
    }
  }

  # Partition Keys
  partition_keys {
    name = "year"
    type = "int"
  }
  partition_keys {
    name = "month"
    type = "int"
  }
  partition_keys {
    name = "week"
    type = "int"
  }
}
########################################
# Athena Named Queries
########################################

# 1. Average Rating by Product Category
resource "aws_athena_named_query" "avg_rating_by_category" {
  name      = "avg_rating_by_category"
  workgroup = aws_athena_workgroup.weekly_reports.name
  database  = aws_glue_catalog_database.processed_db.name
  query     = <<EOT
SELECT product_category, AVG(rating) AS avg_rating
FROM feedback_processed
WHERE year = ? AND week = ?
GROUP BY product_category;
EOT
}

# 2. Top 5 Negative Sentiment Products
resource "aws_athena_named_query" "top_negative_products" {
  name      = "top_negative_products"
  workgroup = aws_athena_workgroup.weekly_reports.name
  database  = aws_glue_catalog_database.processed_db.name
  query     = <<EOT
SELECT product_id, product_category, AVG(sentiment_score) AS avg_sentiment
FROM feedback_processed
WHERE year = ? AND week = ?
GROUP BY product_id, product_category
ORDER BY avg_sentiment ASC
LIMIT 5;
EOT
}

# 3. Region Complaint Count
resource "aws_athena_named_query" "region_complaints" {
  name      = "region_complaints"
  workgroup = aws_athena_workgroup.weekly_reports.name
  database  = aws_glue_catalog_database.processed_db.name
  query     = <<EOT
SELECT region, COUNT(*) AS complaints
FROM feedback_processed
WHERE year = ? AND week = ? AND sentiment_score < 0
GROUP BY region
ORDER BY complaints DESC;
EOT
}