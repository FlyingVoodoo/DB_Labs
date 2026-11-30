-- 1.1. Рейтинг товаров категории по числу складов с положительным остатком.
CREATE OR REPLACE VIEW product_coverage AS
SELECT p.category_id, p.product_id, p.sku,
       COUNT(s.stock_id) FILTER (WHERE s.quantity > 0) AS warehouse_count,
       DENSE_RANK() OVER (
           PARTITION BY p.category_id
           ORDER BY COUNT(s.stock_id) FILTER (WHERE s.quantity > 0) DESC
       ) AS place
FROM products p
LEFT JOIN stock s USING (product_id)
GROUP BY p.category_id, p.product_id;

SELECT * FROM product_coverage ORDER BY category_id, place, sku;

-- 1.2. Интервалы между проведёнными документами склада.
CREATE OR REPLACE VIEW warehouse_events AS
SELECT warehouse_id, document_id, created_at,
       created_at - LAG(created_at) OVER (
           PARTITION BY warehouse_id ORDER BY created_at, document_id
       ) AS since_previous
FROM documents
WHERE status = 'COMPLETED';

SELECT * FROM warehouse_events ORDER BY warehouse_id, created_at, document_id;

-- 1.3. Доля позиции в стоимости отгрузки.
CREATE OR REPLACE VIEW dispatch_shares AS
WITH amounts AS (
    SELECT d.document_id, i.item_id, i.product_id, i.quantity * i.price AS amount
    FROM documents d JOIN document_items i USING (document_id)
    WHERE d.type = 'OUT' AND d.status = 'COMPLETED'
), totals AS (
    SELECT *, SUM(amount) OVER (PARTITION BY document_id) AS document_total
    FROM amounts
)
SELECT *, ROUND(100 * amount / NULLIF(document_total, 0), 2) AS percent_of_total
FROM totals;

SELECT * FROM dispatch_shares ORDER BY document_id, item_id;
