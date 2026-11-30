-- 3. Месячные итоги хранятся для отчёта, чтобы не суммировать отгрузки при каждом запросе.
CREATE MATERIALIZED VIEW IF NOT EXISTS monthly_dispatch AS
SELECT d.warehouse_id, date_trunc('month', d.created_at)::date AS month_start,
       COUNT(DISTINCT d.document_id) AS dispatch_count,
       SUM(i.quantity * i.price) AS dispatch_value
FROM documents d JOIN document_items i USING (document_id)
WHERE d.type = 'OUT' AND d.status = 'COMPLETED'
GROUP BY d.warehouse_id, date_trunc('month', d.created_at)::date;

-- 4. Обновлять раз в сутки после закрытия смены. Для утренней сверки допустима задержка до суток.
REFRESH MATERIALIZED VIEW monthly_dispatch;
SELECT * FROM monthly_dispatch ORDER BY warehouse_id, month_start;
