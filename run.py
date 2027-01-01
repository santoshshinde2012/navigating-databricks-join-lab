"""Run the twelve Spark SQL checks in orders.sql on the supplied synthetic data."""

import argparse
import os
from contextlib import chdir
from pathlib import Path
from tempfile import TemporaryDirectory

from pyspark.sql import SparkSession

HERE = Path(__file__).resolve().parent
SCHEMAS = {
    "orders": "order_id STRING, customer_id STRING, order_ts TIMESTAMP, "
              "status STRING, amount DECIMAL(18,2)",
    "customers": "customer_id STRING, full_name STRING, email STRING, country STRING, "
                 "signup_date DATE, updated_at TIMESTAMP",
}

# Expected output in file order. Compare the exact decimal text, including cents.
EXPECTED = [
    ["1001 1000 248549.79"],
    ["1046 1000 260209.00"],
    ["O00054 384.66 C0134 SG 2026-01-03", "O00054 384.66 C0134 AU 2026-03-29"],
    ["210 200"],
    ["0"],
    ["200 200"],
    ["0"],
    ["1001 1000 248549.79"],
    ["O00501 C0102 2026-05-22 01:56:00 shipped 292.28 2"],
    ["1000 1000 248257.51"],
    ["O00054 2026-02-13 AU 2026-03-29", "O00056 2026-06-08 AU 2026-03-29"],
    ["167"],
]


def run(spark, step, answer):
    for name, schema in SCHEMAS.items():
        table = spark.read.csv(str(HERE / f"{name}.csv"), schema=schema, header=True,
                               enforceSchema=False, mode="FAILFAST")
        table.createOrReplaceTempView(name)

    # One numbered block per scene, with a blank line between blocks.
    blocks = (HERE / "orders.sql").read_text(encoding="utf-8").strip().split("\n\n")
    checks = EXPECTED.copy()
    if answer:
        blocks.extend((HERE / "answer.sql").read_text(encoding="utf-8").strip().split("\n\n"))
        checks.extend([
            ["O00054 2026-02-13 SG 2026-01-03", "O00056 2026-06-08 AU 2026-03-29"],
            ["1001 1000 2 167 0 248549.79"],
        ])
    for block, expected in zip(blocks, checks, strict=True):
        heading, sql = block.split("\n", 1)
        print(f"\n{heading[3:]}")
        if step:
            print(sql)
            input("Press Enter to run ")
        for statement in sql.rstrip(";").split(";"):
            result = spark.sql(statement)
        rows = [list(map(str, row)) for row in result.collect()]
        table = [result.columns, *rows]
        widths = [max(map(len, col)) for col in zip(*table)]
        for row in table:
            print("  ".join(cell.ljust(width) for cell, width in zip(row, widths)).rstrip())
        if [" ".join(row) for row in rows] != expected:
            raise SystemExit(f"Check failed. Expected {expected}")
    print(f"\nAll {len(blocks)} checks passed.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--step", action="store_true", help="show each query and pause")
    parser.add_argument("--answer", action="store_true", help="include the worked exercise")
    args = parser.parse_args()
    os.environ["SPARK_LOCAL_IP"] = "127.0.0.1"
    with TemporaryDirectory() as scratch, chdir(scratch):
        spark = (SparkSession.builder.master("local[2]").appName("Order totals")
                 .config("spark.ui.enabled", "false")
                 .config("spark.ui.showConsoleProgress", "false")
                 .config("spark.sql.session.timeZone", "UTC")
                 .config("spark.sql.shuffle.partitions", "2")
                 .getOrCreate())
        try:
            run(spark, args.step, args.answer)
        finally:
            spark.stop()
