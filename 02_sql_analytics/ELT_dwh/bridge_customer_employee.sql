-- bridge_customer_employee: khách hàng x nhân viên phụ trách trong một khoảng hiệu lực (SRC08).
DROP TABLE IF EXISTS dwh.bridge_customer_employee CASCADE;

CREATE TABLE dwh.bridge_customer_employee (
    territory_id text PRIMARY KEY,
    customer_key bigint NOT NULL REFERENCES dwh.dim_customers (customer_key),
    employee_key bigint NOT NULL REFERENCES dwh.dim_employees (employee_key),
    customer_id text NOT NULL,
    employee_id text NOT NULL,
    region text,
    team text,
    effective_date date,
    expiry_date date,
    version text
);

INSERT INTO dwh.bridge_customer_employee (
    territory_id, customer_key, employee_key, customer_id, employee_id,
    region, team, effective_date, expiry_date, version
)
SELECT
    m.territory_id,
    COALESCE(c.customer_key, -1) AS customer_key,
    COALESCE(e.employee_key, -1) AS employee_key,
    m.customer_id,
    m.employee_id,
    m.region,
    m.team,
    m.effective_date,
    m.expiry_date,
    m.version
FROM staging.stg_territory_mapping AS m
LEFT JOIN dwh.dim_customers AS c ON c.customer_id = m.customer_id
LEFT JOIN dwh.dim_employees AS e
  ON e.employee_id = m.employee_id
 AND m.effective_date BETWEEN e.effective_from AND e.effective_to
ORDER BY m.territory_id;
