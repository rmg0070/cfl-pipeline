import sys
from awsglue.utils import getResolvedOptions
from pyspark.context import SparkContext
from awsglue.context import GlueContext
from awsglue.job import Job
from awsglue.dynamicframe import DynamicFrame
from pyspark.sql.functions import col, lower, to_date, lit, trim, weekofyear, month, year, udf
from pyspark.sql.types import IntegerType, FloatType
from datetime import datetime

# Sentiment
from nltk.sentiment.vader import SentimentIntensityAnalyzer
import nltk
nltk.download('vader_lexicon')

# --- 1. Parse Arguments ---
args = getResolvedOptions(
    sys.argv,
    [
        "JOB_NAME",
        "RAW_S3_PATH",
        "PROCESSED_S3_PATH",
        "START_DATE",
        "END_DATE",
        "YEAR",
        "MONTH",
        "WEEK"
    ]
)

sc = SparkContext()
glueContext = GlueContext(sc)
spark = glueContext.spark_session
job = Job(glueContext)
job.init(args["JOB_NAME"], args)

start_date = args["START_DATE"]
end_date = args["END_DATE"]

# --- 2. Read Weekly Raw Data from S3 ---
df_raw = spark.read.option("header", True).csv(args["RAW_S3_PATH"])

# --- 3. Cast & Clean ---
df_cleaned = (
    df_raw
    .withColumn("rating", col("rating").cast(IntegerType()))
    .withColumn("feedback_date", to_date(col("feedback_date"), "yyyy-MM-dd"))
    .withColumn("customer_id", trim(col("customer_id")))
    .withColumn("feedback_text", lower(trim(col("feedback_text"))))
)

# Filter for the given week
df_week = df_cleaned.filter(
    (col("feedback_date") >= lit(start_date)) &
    (col("feedback_date") <= lit(end_date))
)

# --- 4. Join with Product Metadata ---
# Assuming product metadata is stored in the same S3 bucket as a CSV
product_df = spark.read.option("header", True).csv(f"{args['RAW_S3_PATH']}/product_metadata.csv")
df_enriched = df_week.join(product_df, on="product_id", how="left")

# --- 5. Add Sentiment Score ---
sid = SentimentIntensityAnalyzer()

def get_sentiment(text):
    if text is None:
        return 0.0
    return float(sid.polarity_scores(text)["compound"])

sentiment_udf = udf(get_sentiment, FloatType())
df_enriched = df_enriched.withColumn("sentiment_score", sentiment_udf(col("feedback_text")))

# --- 6. Add Partition Columns ---
df_enriched = (
    df_enriched
    .withColumn("year", lit(int(args["YEAR"])))
    .withColumn("month", lit(int(args["MONTH"])))
    .withColumn("week", lit(int(args["WEEK"])))
)

# --- 7. Write Processed Data to Partitioned S3 ---
final_dyf = DynamicFrame.fromDF(df_enriched, glueContext, "final_dyf")

glueContext.write_dynamic_frame.from_options(
    frame=final_dyf,
    connection_type="s3",
    format="parquet",
    connection_options={
        "path": args["PROCESSED_S3_PATH"],
        "partitionKeys": ["year", "month", "week"]
    },
    transformation_ctx="datasink"
)

job.commit()
