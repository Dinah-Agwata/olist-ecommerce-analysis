import sqlite3
import pandas as pd
from pathlib import Path

data_dir = Path("data")
conn = sqlite3.connect("olist.db")

for csv_file in sorted(data_dir.glob("*.csv")):
    table_name = csv_file.stem
    df = pd.read_csv(csv_file)
    df.to_sql(table_name, conn, if_exists="replace", index=False)
    print(f"{table_name}: {df.shape[0]} rows, {df.shape[1]} columns")

conn.close()