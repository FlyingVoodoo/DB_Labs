WITH march_issues AS (
    SELECT d.warehouse_id, i.product_id, i.quantity
    FROM documents d JOIN document_items i USING (document_id)
    WHERE d.type = 'OUT' AND d.status = 'COMPLETED'
      AND d.created_at >= DATE '2026-03-01' AND d.created_at < DATE '2026-04-01'
), consumption AS (
    SELECT warehouse_id, product_id, SUM(quantity) AS issued
    FROM march_issues
    GROUP BY warehouse_id, product_id
), shortages AS (
    SELECT s.warehouse_id, s.product_id, s.quantity, p.min_stock_level - s.quantity AS shortage,
           COALESCE(c.issued, 0) AS issued
    FROM stock s JOIN products p USING (product_id)
    LEFT JOIN consumption c USING (warehouse_id, product_id)
    WHERE s.quantity < p.min_stock_level
)
SELECT w.name AS warehouse, p.sku, p.name, p.unit, t.quantity AS on_hand,
       t.shortage, t.issued AS issued_in_march,
       ROUND(t.quantity * 31.0 / NULLIF(t.issued, 0), 1) AS days_of_supply
FROM shortages t JOIN warehouses w USING (warehouse_id)
JOIN products p USING (product_id)
ORDER BY days_of_supply ASC NULLS LAST, w.warehouse_id, p.sku;
