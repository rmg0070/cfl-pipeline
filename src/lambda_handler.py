import boto3
import os
import logging

logger = logging.getLogger()
logger.setLevel(logging.INFO)

glue_client = boto3.client("glue")

def lambda_handler(event, context):
    # Get environment variables
    glue_job_name = os.environ.get("GLUE_JOB_NAME")
    database_name = os.environ.get("DATABASE_NAME")
    table_name = os.environ.get("TABLE_NAME")
    processed_s3_path = os.environ.get("PROCESSED_S3_PATH")

    try:
        logger.info(f"Starting Glue job: {glue_job_name}")

        # The arguments that will be passed to the Glue script
        arguments = {
            "--DATABASE_NAME": database_name,
            "--TABLE_NAME": table_name,
            "--PROCESSED_S3_PATH": processed_s3_path
        }

        response = glue_client.start_job_run(
            JobName=glue_job_name,
            Arguments=arguments
        )

        job_run_id = response['JobRunId']
        logger.info(f"Successfully started Glue job run with Run ID: {job_run_id}")

        return {
            'statusCode': 200,
            'body': f'Glue job started successfully with Run ID: {job_run_id}'
        }

    except Exception as e:
        logger.error(f"Error starting Glue job: {e}")
        raise e
