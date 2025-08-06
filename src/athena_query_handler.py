import boto3
import os
import time
from datetime import datetime

athena = boto3.client("athena")

def run_named_query(named_query_id, database, output_location, year, week):
    # Get the query definition
    query_info = athena.get_named_query(NamedQueryId=named_query_id)
    query_string = query_info["NamedQuery"]["QueryString"]

    # Replace placeholders with actual values
    query_string = query_string.replace("?", str(year), 1)
    query_string = query_string.replace("?", str(week), 1)

    # Start Athena query execution
    print(f"Running SQL for query ID {named_query_id}:\n{query_string}")

    response = athena.start_query_execution(
        QueryString=query_string,
        QueryExecutionContext={"Database": database},
        ResultConfiguration={"OutputLocation": output_location}
    )
    execution_id = response["QueryExecutionId"]

    # Wait for completion
    while True:
        status = athena.get_query_execution(QueryExecutionId=execution_id)
        state = status["QueryExecution"]["Status"]["State"]
        if state in ["SUCCEEDED", "FAILED", "CANCELLED"]:
            break
        time.sleep(2)

    if state != "SUCCEEDED":
        reason = status["QueryExecution"]["Status"].get("StateChangeReason", "Unknown error")
        print(f"Athena query failed: {reason}")
        raise Exception(f"Athena query failed with state: {state}. Reason: {reason}")

    return execution_id

def lambda_handler(event, context):
    database = os.environ["ATHENA_DATABASE"]
    output_bucket = os.environ["ATHENA_OUTPUT_S3"]
    named_queries = {
        "avg_rating_by_category": os.environ["NAMED_QUERY_AVG_RATING_ID"],
        "top_negative_products": os.environ["NAMED_QUERY_NEGATIVE_PRODUCTS_ID"],
        "region_complaints": os.environ["NAMED_QUERY_REGION_COMPLAINTS_ID"]
    }

    today = datetime.utcnow().date()
    year = today.isocalendar()[0]
    week = today.isocalendar()[1]

    for name, nq_id in named_queries.items():
        print(f"Running Athena named query: {name} for Year {year} Week {week}")
        execution_id = run_named_query(nq_id, database, output_bucket, year, week)
        print(f"Query {name} completed successfully. Execution ID: {execution_id}")
