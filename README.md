Scenario: S3 — Food Ordering

# CMPE 351 – PostgreSQL Database Project

## Project: Lezzet Durağı

This project designs and implements a PostgreSQL database for a restaurant chain's food ordering, inventory, delivery, and payment operations.

## Milestones
- M1: Requirements, ER Diagram, Normalization
- M2: Schema, Sample Data, SQL Queries, Views
- Final: Procedures, Triggers, Transactions, Security, Testing

## Verify B2 normalization

Run this from the project folder:

```bash
psql -X -v ON_ERROR_STOP=1 -d lezzet_duragi -f sql/b2_lossless_check.sql
```

Expected: three PASS notices followed by ROLLBACK. The reconstructed
export has zero differing rows, both customer phone numbers are preserved,
and joining delivery fees on branch alone produces three extra rows.


## M2 - Database Implementation

The database schema, sample data, views and 20 SQL
queries have been implemented in PostgreSQL.

### Build Instructions

Run the following commands from the project directory:

    createdb lezzet_m2
    bash build.sh lezzet_m2

### Test Results

Tested on December 11, 2026.

- All 20 SQL queries executed successfully.
- Seed data consistency checks passed.
- Negative stock was rejected.
- Zero order quantity was rejected.
- Referenced customer deletion was rejected.

### Sample Data

- 40 customers
- 120 customer orders
- 342 order lines
- 80 branch stock records