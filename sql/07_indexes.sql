BEGIN;
-- malzeme üzerinden tarif tablosuna yapılan join için foreign key indexi
CREATE INDEX IF NOT EXISTS recipe_line_ingredient_idx ON food.recipe_line(ingredient_id);
-- önce şube eşitliği sonra tarih aralığı kullanıldığı için sıra böyle
CREATE INDEX IF NOT EXISTS movement_branch_time_idx ON food.stock_movement(branch_id,movement_time);
-- sadece satın alma hareketlerini arayan sorgular için partial index
CREATE INDEX IF NOT EXISTS movement_purchase_time_idx ON food.stock_movement(movement_time) WHERE movement_type='PURCHASE';
-- büyük küçük harf farkı olmadan email aramak için expression index
CREATE INDEX IF NOT EXISTS customer_lower_email_idx ON food.customer(lower(email));
CREATE INDEX IF NOT EXISTS movement_time_idx ON food.stock_movement(movement_time);
COMMIT;
