resource "aws_s3_bucket" "raw_data" {
  bucket = "${var.project_name}-${var.dataset_name}-${var.environment}-raw-data"
}

resource "aws_s3_bucket" "processed_data" {
  bucket = "${var.project_name}-${var.dataset_name}-${var.environment}-processed-data"
}

resource "aws_s3_bucket_lifecycle_configuration" "processed_data_lifecycle" {
  bucket = aws_s3_bucket.processed_data.id

  rule {
    id     = "ArchiveAfter30Days"
    status = "Enabled"
    filter {}
    transition {
      days          = 30
      storage_class = "GLACIER_IR"
    }
  }
}
