-- fact_sales: bán hàng trực tiếp. Grain: 1 sản phẩm trong 1 đơn (order_id + product_id).
DROP TABLE IF EXISTS dwh.fact_sales CASCADE;

CREATE TABLE dwh.fact_sales (
    sales_key bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_id text NOT NULL,
    product_id text NOT NULL,
    order_date date NOT NULL,
    date_key integer NOT NULL REFERENCES dwh.dim_date (date_key),
    employee_key bigint NOT NULL REFERENCES dwh.dim_employees (employee_key),
    customer_key bigint NOT NULL REFERENCES dwh.dim_customers (customer_key),
    product_key bigint NOT NULL REFERENCES dwh.dim_products (product_key),
    sales_region text,
    sales_province text,
    sales_channel text,
    quantity numeric,
    unit_price numeric,
    discount_pct numeric,
    discount_amount numeric,
    gross_amount numeric,               -- trước chiết khấu
    net_amount numeric,                 -- sau chiết khấu (doanh thu của dòng)
    cost_amount numeric,                -- số lượng x giá vốn
    delivery_status text,
    is_delivered boolean NOT NULL,      -- chỉ dòng Delivered được tính doanh thu
    is_cancelled boolean NOT NULL,
    payment_method text,
    payment_status text,
    is_promo_period boolean NOT NULL,   -- bán trong thời gian có khuyến mãi cho sản phẩm, kênh và vùng này
    UNIQUE (order_id, product_id)
);

INSERT INTO dwh.fact_sales (
    order_id, product_id, order_date, date_key, employee_key, customer_key, product_key,
    sales_region, sales_province, sales_channel, quantity, unit_price, discount_pct,
    discount_amount, gross_amount, net_amount, cost_amount, delivery_status, is_delivered,
    is_cancelled, payment_method, payment_status, is_promo_period
)
SELECT
    s.order_id,
    s.product_id,
    s.order_date,
    d.date_key,
    COALESCE(e.employee_key, -1) AS employee_key,
    COALESCE(c.customer_key, -1) AS customer_key,
    COALESCE(p.product_key, -1) AS product_key,
    s.region AS sales_region,
    s.province AS sales_province,
    s.channel AS sales_channel,
    s.quantity,
    s.unit_price,
    s.discount_pct,
    s.discount_amount,
    s.gross_amount,
    s.net_amount,
    s.quantity * p.cost_price AS cost_amount,
    s.delivery_status,
    s.delivery_status = 'Delivered' AS is_delivered,
    s.delivery_status = 'Cancelled' AS is_cancelled,
    s.payment_method,
    s.payment_status,
    EXISTS (
        SELECT 1
        FROM dwh.bridge_promotion_product AS b
        JOIN dwh.dim_promotions AS pr USING (promotion_key)
        WHERE b.product_id = s.product_id
          AND s.order_date BETWEEN pr.start_date AND pr.end_date
          AND pr.target_channel IN ('All', s.channel)
          AND pr.target_region IN ('All', s.region)
    ) AS is_promo_period
FROM staging.stg_sales_transactions AS s
LEFT JOIN dwh.dim_date AS d ON d.full_date = s.order_date
LEFT JOIN dwh.dim_employees AS e
  ON e.employee_id = s.employee_id
 AND s.order_date BETWEEN e.effective_from AND e.effective_to
LEFT JOIN dwh.dim_customers AS c ON c.customer_id = s.customer_id
LEFT JOIN dwh.dim_products AS p ON p.product_id = s.product_id
ORDER BY s.order_date, s.order_id, s.product_id;