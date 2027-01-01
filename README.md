# Why did a join add 11,659.21?

Follow one order through the Spark SQL in [orders.sql](orders.sql). The two CSVs are the synthetic Chapter 4 fixtures from *Navigating Databricks*. The lab runs locally, without a Databricks account.

## Run the lab

Use Python 3.12 and Java 17. In this folder, run the commands below on macOS or Linux.

```sh
python3.12 -m venv .venv
source .venv/bin/activate
python -m pip install pyspark==4.0.0
python run.py --step
```

Press Enter to run each query. Use `python run.py` to check all 12 results in one pass. The runner reads the CSVs, creates temporary views and keeps amounts in `DECIMAL(18,2)`. It stops at the first unexpected result.

## Follow the rows

| Step | Order rows | Distinct order IDs | Sum of amounts |
| --- | ---: | ---: | ---: |
| 01 · Original file | 1,001 | 1,000 | 248,549.79 |
| 02 · Join every customer version | 1,046 | 1,000 | 260,209.00 |
| 08 · Join the latest record for each customer | 1,001 | 1,000 | 248,549.79 |
| 10 · Also remove the exact copy of order O00501 | 1,000 | 1,000 | 248,257.51 |

Order `O00054` matches two records for customer `C0134`. The first join counts its 384.66 twice. Before ranking customers, check for tied or missing update times. After ranking, check that every order has a match. Keep the duplicate order in place until you have isolated the join error.

These totals include cancelled orders, five missing statuses and one negative amount. Recognized revenue would need a separate business rule.

## Which country gets the order?

The latest customer record places both orders in AU. The February order predates the March update. An update timestamp alone cannot establish where someone lived when they ordered. Step 12 finds **167 raw order rows** with no customer update at or before the order timestamp. What history would you need for a report by country on the order date?

**Try it yourself.** Find the last country on file at each order time. Keep both copies of `O00501` and leave the country unknown where there is no earlier record.

When you’re ready, compare your query with [the worked answer](answer.sql). Run `python run.py --answer` to include two extra checks after the original 12. The first shows the history for the two example orders. The second checks the counts, timestamps and total across the file.
