
import boto3
import os
import logging
from datetime import datetime, timedelta

logger = logging.getLogger()
logger.setLevel(logging.INFO)

glue_client = boto3.client("glue")

def lambda_handler(event, context):
    glue_job_name = os.environ.get("GLUE_JOB_NAME")
    database_name = os.environ.get("DATABASE_NAME")
    table_name = os.environ.get("TABLE_NAME")
    processed_s3_path = os.environ.get("PROCESSED_S3_PATH")
    raw_s3_path = os.environ.get("RAW_S3_PATH")  # Base raw data bucket path

    try:
        # Determine last week's date range (Sunday to Saturday, adjust as needed)
        today = datetime.utcnow().date()
        last_sunday = today - timedelta(days=today.weekday() + 1)  # previous Sunday
        last_saturday = last_sunday + timedelta(days=6)

        year = last_sunday.year
        month = f"{last_sunday.month:02d}"
        week_number = last_sunday.isocalendar()[1]  # ISO week number

        logger.info(f"Processing week {week_number} ({last_sunday} to {last_saturday})")

        # Arguments for Glue ETL
        arguments = {
            "--DATABASE_NAME": database_name,
            "--TABLE_NAME": table_name,
            "--PROCESSED_S3_PATH": processed_s3_path,
            "--RAW_S3_PATH": raw_s3_path,
            "--YEAR": str(year),
            "--MONTH": month,
            "--WEEK": str(week_number),
            "--START_DATE": last_sunday.strftime("%Y-%m-%d"),
            "--END_DATE": last_saturday.strftime("%Y-%m-%d")
        }

        logger.info(f"Starting Glue job '{glue_job_name}' with arguments: {arguments}")

        response = glue_client.start_job_run(
            JobName=glue_job_name,
            Arguments=arguments
        )

        job_run_id = response['JobRunId']
        logger.info(f"Successfully started Glue job run with Run ID: {job_run_id}")

        return {
            'statusCode': 200,
            'body': f"Glue job started successfully for week {week_number} ({last_sunday} to {last_saturday})"
        }

    except Exception as e:
        logger.error(f"Error starting Glue job: {e}", exc_info=True)
        raise e
