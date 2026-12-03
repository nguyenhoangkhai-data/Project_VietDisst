-- fact_returns: phiếu trả hàng. Grain: 1 phiếu (return_id), nối về dòng bán gốc.
DROP TABLE IF EXISTS dwh.fact_returns CASCADE;

CREATE TABLE dwh.fact_returns (
    return_key bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    return_id text NOT NULL UNIQUE,
    original_order_id text NOT NULL,
    product_id text NOT NULL,
    original_sales_key bigint REFERENCES dwh.fact_sales (sales_key),   -- NULL nếu không thấy dòng gốc
    return_date date NOT NULL,
    date_key integer NOT NULL REFERENCES dwh.dim_date (date_key),       -- kỳ ghi nhận = ngày trả
    employee_key bigint NOT NULL REFERENCES dwh.dim_employees (employee_key),
    customer_key bigint NOT NULL REFERENCES dwh.dim_customers (customer_key),
    product_key bigint NOT NULL REFERENCES dwh.dim_products (product_key),
    return_region text,
    return_province text,
    return_quantity numeric,
    unit_price numeric,                 -- đơn giá trước chiết khấu (giống dòng gốc)
    return_amount numeric,              -- giá trị trả theo nguồn = số lượng x đơn giá
    return_reason text,
    status text,
    is_processed boolean NOT NULL       -- TRUE thì trừ vào doanh thu thuần
);

INSERT INTO dwh.fact_returns (
    return_id, original_order_id, product_id, original_sales_key, return_date, date_key,
    employee_key, customer_key, product_key,
    return_region, return_province, return_quantity, unit_price, return_amount,
    return_reason, status, is_processed
)
SELECT
    r.return_id,
    r.original_order_id,
    r.product_id,
    f.sales_key AS original_sales_key,
    r.return_date,
    d.date_key,
    -- Ưu tiên khóa của dòng bán gốc; nếu không thấy dòng gốc thì tra theo mã trên phiếu trả.
    COALESCE(f.employee_key, e.employee_key, -1) AS employee_key,
    COALESCE(f.customer_key, c.customer_key, -1) AS customer_key,
    COALESCE(f.product_key, p.product_key, -1) AS product_key,
    r.region AS return_region,
    r.province AS return_province,
    r.return_quantity,
    r.unit_price,
    r.return_amount,
    r.return_reason,
    r.status,
    r.status = 'Đã xử lý' AS is_processed
FROM staging.stg_return_transactions AS r
LEFT JOIN dwh.fact_sales AS f
  ON f.order_id = r.original_order_id AND f.product_id = r.product_id
LEFT JOIN dwh.dim_date AS d ON d.full_date = r.return_date
LEFT JOIN dwh.dim_employees AS e
  ON e.employee_id = r.employee_id
 AND r.return_date BETWEEN e.effective_from AND e.effective_to
LEFT JOIN dwh.dim_customers AS c ON c.customer_id = r.customer_id
LEFT JOIN dwh.dim_products AS p ON p.product_id = r.product_id
ORDER BY r.return_date, r.return_id;
