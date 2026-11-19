SELECT d.document_id, d.created_at, d.type, d.status, w.name AS warehouse,
       s.name AS supplier, p.sku, p.name AS product, i.quantity, p.unit,
       i.price, i.quantity * i.price AS line_amount
FROM documents d
JOIN warehouses w USING (warehouse_id)
LEFT JOIN suppliers s USING (supplier_id)
JOIN document_items i USING (document_id)
JOIN products p USING (product_id)
ORDER BY d.created_at, d.document_id, i.item_id;

SELECT c.name AS category, p.sku, p.name
FROM products p
JOIN categories c USING (category_id)
LEFT JOIN document_items i USING (product_id)
WHERE i.item_id IS NULL
ORDER BY c.name, p.sku;

SELECT w.name AS warehouse, p.sku, p.name, s.quantity, p.min_stock_level,
       p.min_stock_level - s.quantity AS shortage, p.unit
FROM stock s
JOIN warehouses w USING (warehouse_id)
JOIN products p USING (product_id)
JOIN categories c USING (category_id)
WHERE c.name = 'Продукты питания' AND s.quantity < p.min_stock_level
ORDER BY shortage DESC, w.warehouse_id, p.sku;

SELECT w.warehouse_id, w.name,
       COUNT(*) FILTER (WHERE d.status = 'DRAFT') AS drafts,
       COUNT(*) FILTER (WHERE d.status = 'COMPLETED') AS completed,
       COUNT(*) FILTER (WHERE d.status = 'CANCELLED') AS cancelled
FROM warehouses w LEFT JOIN documents d USING (warehouse_id)
GROUP BY w.warehouse_id, w.name
ORDER BY completed DESC, w.warehouse_id;

WITH deliveries AS (
    SELECT d.supplier_id, d.document_id, SUM(i.quantity * i.price) AS amount
    FROM documents d JOIN document_items i USING (document_id)
    WHERE d.type = 'IN' AND d.status = 'COMPLETED'
    GROUP BY d.supplier_id, d.document_id
)
SELECT s.name, COUNT(*) AS deliveries, SUM(t.amount) AS total_amount,
       ROUND(AVG(t.amount), 2) AS avg_delivery_amount
FROM suppliers s JOIN deliveries t USING (supplier_id)
GROUP BY s.supplier_id, s.name
HAVING SUM(t.amount) >= 10000
ORDER BY total_amount DESC, s.supplier_id;

SELECT date_trunc('month', d.created_at)::date AS month,
       SUM(CASE WHEN d.type = 'IN' THEN i.quantity * i.price ELSE 0 END) AS receipt_amount,
       SUM(CASE WHEN d.type = 'OUT' THEN i.quantity * i.price ELSE 0 END) AS issue_amount
FROM documents d JOIN document_items i USING (document_id)
WHERE d.status = 'COMPLETED'
GROUP BY month
ORDER BY month;
