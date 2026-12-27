# SQL performance lab

Four slow Oracle queries, why they are slow, and how to rewrite them. Each pair runs on 400,000 orders, and the lab checks that both versions return the same rows.

| Case | Blocks read before | After | Change |
|---|---:|---:|---:|
| 1. Function on a column | 7,005 | 1,035 | -85% |
| 2. Wrong data type | 6,496 | 4 | -99.9% |
| 3. Subquery for every row | 13,081 | 6,586 | -49% |
| 4. Reading a table twice | 32,668 | 6,495 | -80% |

Measured on Oracle Free 23.26 in Docker. The lab counts blocks read instead of seconds, because time changes with the machine and the cache. Your numbers may differ a little. The indexes are the same before and after: only the query changes.

## Why they were slow

1. **Function on a column.** `to_char(order_date, …) = '2025-03-15'` hides the column from its index, so Oracle reads the whole table. A date range can use the index.
2. **Wrong data type.** `order_ref` is text. Comparing it with a number makes Oracle convert every row, and the index is lost. Quotes around the value fix it.
3. **Subquery for every row.** Three subqueries look up the same orders three times. One join with `group by` reads them once.
4. **Reading a table twice.** Finding each customer's latest order with a subquery reads the table more than once. `rank()` does it in one pass.

## Run it

You need Docker.

```bash
docker compose up -d       # wait until 'docker logs sql-lab' says DATABASE IS READY TO USE
./lab.sh setup             # create the data
./lab.sh compare           # measure every case
./lab.sh plan 1            # see both execution plans of case 1
```

To add a case, create a folder in `cases/` with a `before.sql` and an `after.sql`, without a semicolon at the end.
