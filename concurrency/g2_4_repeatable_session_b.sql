BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT count(*) AS n FROM food.write_skew_demo WHERE courier_id=7 \gset
\echo observed_count :n
SELECT :n < 3 AS allowed \gset
\prompt 'Both read 2 (B waits for A commit)? Press Enter: ' go
\if :allowed
INSERT INTO food.write_skew_demo VALUES (409,7);
\endif
COMMIT;
SELECT count(*) AS active_deliveries FROM food.write_skew_demo WHERE courier_id=7;
