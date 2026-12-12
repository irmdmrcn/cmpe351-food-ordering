BEGIN;
SELECT ingredient_id FROM food.branch_stock WHERE branch_id=1 AND ingredient_id IN (1,2) ORDER BY ingredient_id FOR UPDATE;
\prompt 'Start B, then press Enter: ' go
COMMIT;
