# ================================================
# Load my bank CSV file into a table (beginner version)
# ================================================

# Step 1: Read the CSV file from the lakehouse "Files" folder
df = spark.read.csv("Files/bank_transactions.csv", header=True, inferSchema=True)

# Step 2: Rename the column with a space and brackets
#         (tables do not allow names like "TransactionAmount (INR)")
df = df.withColumnRenamed("TransactionAmount (INR)", "TransactionAmountINR")

# Step 3: Turn the date text (like 2/8/16) into a real date
from pyspark.sql.functions import to_date
df = df.withColumn("TransactionDate", to_date("TransactionDate", "d/M/yy"))

# Step 4: Save it as a table called bank_transactions
df.write.mode("overwrite").option("overwriteSchema", "true").saveAsTable("bank_transactions")

# Step 5: Check the result
print("Rows loaded:", df.count())
display(df.limit(5))
