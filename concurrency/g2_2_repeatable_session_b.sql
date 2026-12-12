BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT current_balance FROM food.wallet WHERE customer_id=1;
\prompt 'A committed? Press Enter: ' go
UPDATE food.wallet SET current_balance=800 WHERE customer_id=1;
COMMIT;
SELECT current_balance FROM food.wallet WHERE customer_id=1;
