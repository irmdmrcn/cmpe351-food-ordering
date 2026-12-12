BEGIN;
SELECT ingredient_id FROM food.branch_stock WHERE branch_id=1 AND ingredient_id=1 FOR UPDATE;
\prompt 'B locked row 2? Press Enter: ' go
SELECT ingredient_id FROM food.branch_stock WHERE branch_id=1 AND ingredient_id=2 FOR UPDATE;
ROLLBACK;
