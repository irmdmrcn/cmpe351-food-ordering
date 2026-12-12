DROP TABLE IF EXISTS food.write_skew_demo;
CREATE TABLE food.write_skew_demo(order_id integer PRIMARY KEY,courier_id integer NOT NULL);
INSERT INTO food.write_skew_demo VALUES (413,7),(417,7);
