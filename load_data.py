import sqlite3
import pandas as pd
from pathlib import Path

data_dir = Path("data") 
print(data_dir)

csv_files = sorted(data_dir.glob("*.csv"))
print(csv_files)

df = pd.read_csv("data/olist_customers_dataset.csv")
print(df.head())
print(df.shape)

conn = sqlite3.connect("olist.db")
print("connected")

for csv_file in csv_files:
    table_name = csv_file.stem
    df = pd.read_csv(csv_file)
    df.to_sql(table_name, conn, if_exists="replace", index=False)
    print(f"{table_name}: {df.shape[0]} rows, {df.shape[1]} columns")

conn.close()


