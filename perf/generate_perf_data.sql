\set ON_ERROR_STOP on
BEGIN;
SET LOCAL search_path = food, pg_temp;
-- performans deneyi için ayrı veritabanında dengeli stok hareketleri ekliyoruz
DO $$ BEGIN
 IF current_database() <> 'lezzet_perf' THEN RAISE EXCEPTION 'Use lezzet_perf only'; END IF;
 IF (SELECT count(*) FROM stock_movement) >= 300000 THEN RAISE EXCEPTION 'Performance data already exists'; END IF;
END $$;
CREATE TEMP TABLE perf_keys ON COMMIT DROP AS
SELECT branch_id, ingredient_id, row_number() OVER (ORDER BY branch_id,ingredient_id) - 1 AS n FROM branch_stock;
-- önce giriş sonra aynı miktarda çıkış yaparak mevcut stok miktarını koruyoruz
INSERT INTO stock_movement(branch_id,ingredient_id,quantity_change,movement_time,movement_type)
SELECT k.branch_id,k.ingredient_id,0.001, timestamptz '2026-01-01 00:00:00+03' + (g % 360)*interval '1 day' + (g % 1440)*interval '1 minute','ADJUSTMENT'
FROM generate_series(0,149999) g JOIN perf_keys k ON k.n=g%(SELECT count(*) FROM perf_keys);
INSERT INTO stock_movement(branch_id,ingredient_id,quantity_change,movement_time,movement_type)
SELECT k.branch_id,k.ingredient_id,-0.001,timestamptz '2026-01-01 00:00:00+03' + (g % 360)*interval '1 day' + (g % 1440)*interval '1 minute' + interval '1 second','ADJUSTMENT'
FROM generate_series(0,149999) g JOIN perf_keys k ON k.n=g%(SELECT count(*) FROM perf_keys);
DO $$ BEGIN
 IF EXISTS (SELECT 1 FROM branch_stock s LEFT JOIN stock_movement m USING(branch_id,ingredient_id) GROUP BY s.branch_id,s.ingredient_id,s.on_hand HAVING s.on_hand<>coalesce(sum(m.quantity_change),0)) THEN RAISE EXCEPTION 'Ledger mismatch'; END IF;
END $$;
COMMIT;
ANALYZE food.stock_movement;
SELECT count(*) AS total_stock_movements FROM food.stock_movement;
