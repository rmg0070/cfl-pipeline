import pandas as pd

# Path to your downloaded parquet file
file_path = "/home/manish/Downloads/my.parquet"  # e.g., "000000_0.parquet"

# Read the parquet file
df = pd.read_parquet(file_path, engine="pyarrow")  # or engine="fastparquet"

# Print first 5 rows
print(len(df))

# Print all rows
print(df.to_string())
