WITH balances AS (
    SELECT p.product_id, p.category_id, p.sku, p.unit, COALESCE(SUM(s.quantity), 0) AS qty
    FROM products p LEFT JOIN stock s USING (product_id)
    GROUP BY p.product_id, p.category_id, p.sku, p.unit
)
SELECT c.name AS category, b.sku, b.qty, b.unit
FROM balances b JOIN categories c USING (category_id)
WHERE b.qty > (SELECT AVG(peer.qty) FROM balances peer
               WHERE peer.category_id = b.category_id AND peer.unit = b.unit)
ORDER BY c.name, b.qty DESC, b.sku;

SELECT s.supplier_id, s.name, s.email
FROM suppliers s
WHERE EXISTS (SELECT 1 FROM documents d WHERE d.supplier_id = s.supplier_id
              AND d.type = 'IN' AND d.status = 'CANCELLED')
ORDER BY s.supplier_id;

SELECT w.name AS warehouse, p.sku, s.quantity, p.unit
FROM stock s JOIN warehouses w USING (warehouse_id)
JOIN products p USING (product_id)
WHERE s.quantity > 0 AND NOT EXISTS (
    SELECT 1 FROM documents d JOIN document_items i USING (document_id)
    WHERE d.warehouse_id = s.warehouse_id AND i.product_id = s.product_id
      AND d.type = 'OUT' AND d.status = 'COMPLETED'
)
ORDER BY w.warehouse_id, p.sku;

SELECT w.warehouse_id, w.name,
       (SELECT MAX(d.created_at) FROM documents d
        WHERE d.warehouse_id = w.warehouse_id
          AND d.type = 'IN' AND d.status = 'COMPLETED') AS last_receipt
FROM warehouses w
ORDER BY last_receipt DESC NULLS LAST, w.warehouse_id;
