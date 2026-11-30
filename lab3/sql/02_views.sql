-- 2.1. Остатки и дефицит по складам.
CREATE OR REPLACE VIEW warehouse_balances AS
SELECT s.stock_id, w.name AS warehouse, p.sku, p.name AS product, p.unit,
       s.quantity, GREATEST(p.min_stock_level - s.quantity, 0) AS shortage
FROM stock s
JOIN warehouses w USING (warehouse_id)
JOIN products p USING (product_id);

-- 2.2. Товары на первом месте в каждой категории.
SELECT c.name AS category, r.sku, r.warehouse_count
FROM product_coverage r JOIN categories c USING (category_id)
WHERE r.place = 1
ORDER BY c.name, r.sku;

-- 2.3. Редактирование положительных остатков.
CREATE OR REPLACE VIEW positive_stock AS
SELECT stock_id, warehouse_id, product_id, quantity
FROM stock
WHERE quantity > 0
WITH CHECK OPTION;
