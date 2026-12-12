BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT current_balance FROM food.wallet WHERE customer_id=1;
\prompt 'Both sessions read? Press Enter to continue: ' go
UPDATE food.wallet SET current_balance=900 WHERE customer_id=1;
COMMIT;
