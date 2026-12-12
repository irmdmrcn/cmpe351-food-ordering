BEGIN;
SELECT ingredient_id FROM food.branch_stock WHERE branch_id=1 AND ingredient_id=2 FOR UPDATE;
\prompt 'A is waiting? Press Enter: ' go
SELECT ingredient_id FROM food.branch_stock WHERE branch_id=1 AND ingredient_id=1 FOR UPDATE;
ROLLBACK;
