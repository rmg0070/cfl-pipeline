import sys
from awsglue.transforms import *
from awsglue.utils import getResolvedOptions
from pyspark.context import SparkContext
from awsglue.context import GlueContext
from awsglue.job import Job
from awsglue.dynamicframe import DynamicFrame
from pyspark.sql.functions import col, lower, to_date, lit, when, trim
from pyspark.sql.types import IntegerType
from datetime import datetime

# --- Boilerplate: Initialize Glue and Spark ---
args = getResolvedOptions(sys.argv, ["JOB_NAME", "DATABASE_NAME", "TABLE_NAME", "PROCESSED_S3_PATH"])
sc = SparkContext()
glueContext = GlueContext(sc)
spark = glueContext.spark_session
job = Job(glueContext)
job.init(args["JOB_NAME"], args)

# --- 1. Read Data from the Glue Data Catalog ---
# This reads the table created by your crawler
datasource = glueContext.create_dynamic_frame.from_catalog(
    database=args["DATABASE_NAME"],
    table_name=args["TABLE_NAME"],
    transformation_ctx="datasource"
)

# Convert to a Spark DataFrame for easier manipulation
df = datasource.toDF()

# --- 2. Clean and Transform the Data ---

# Handle missing values and correct data types
df_cleaned = df.withColumn("star_rating", col("star_rating").cast(IntegerType())) \
               .withColumn("helpful_votes", col("helpful_votes").cast(IntegerType())) \
               .na.fill(value=0, subset=["star_rating", "helpful_votes"]) \
               .na.fill(value="", subset=["review_title", "review_text"])

# Standardize text fields and remove placeholder error messages
df_transformed = df_cleaned.withColumn("review_title", lower(trim(col("review_title")))) \
                           .withColumn("review_text_cleaned",
                                       when(col("review_text").contains("something went wrong"), "")
                                       .otherwise(lower(trim(col("review_text"))))
                                      )

# Convert review_date to a standard date format
df_final = df_transformed.withColumn("review_date", to_date(col("review_date"), "M/d/yy")) \
                         .withColumn("processing_date", lit(datetime.now().strftime('%Y-%m-%d'))) \
                         .drop("review_text") # Drop original text column

# --- 3. Write the Cleaned Data to the Processed S3 Bucket ---

# Convert back to a DynamicFrame before writing
final_dyf = DynamicFrame.fromDF(df_final, glueContext, "final_dyf")

# Write to S3 in Parquet format, partitioned by the date it was processed
glueContext.write_dynamic_frame.from_options(
    frame=final_dyf,
    connection_type="s3",
    format="parquet",
    connection_options={
        "path": args["PROCESSED_S3_PATH"],
        "partitionKeys": ["processing_date"]
    },
    transformation_ctx="datasink"
)

# --- Boilerplate: Commit the Job ---
job.commit()
