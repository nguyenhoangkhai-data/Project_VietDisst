-- dim_date: lịch 2022-2026 (1.826 ngày). Năm tài chính bắt đầu 01/09.
DROP TABLE IF EXISTS dwh.dim_date CASCADE;

CREATE TABLE dwh.dim_date (
    date_key integer PRIMARY KEY,           -- YYYYMMDD
    full_date date NOT NULL UNIQUE,
    month_start_date date NOT NULL,
    week_start_date date NOT NULL,          -- thứ Hai đầu tuần
    calendar_year integer NOT NULL,
    calendar_quarter integer NOT NULL,
    calendar_month integer NOT NULL,
    day_of_month integer NOT NULL,
    day_of_week integer NOT NULL,           -- 1 = Monday ... 7 = Sunday (ISO)
    day_name text NOT NULL,
    week_of_year integer NOT NULL,          -- tuần ISO
    iso_year integer NOT NULL,
    is_weekend boolean NOT NULL,
    year_month_key integer NOT NULL,        -- 202401, dùng để sắp xếp nhãn tháng
    month_label text NOT NULL,              -- Jan 2024
    month_name text NOT NULL,               -- Jan
    quarter_label text NOT NULL,            -- Q1/2024
    half_year_label text NOT NULL,          -- H1/2024
    week_label text NOT NULL,               -- W01/2024
    fiscal_year integer NOT NULL,
    fiscal_year_label text NOT NULL,        -- FY2023
    fiscal_month integer NOT NULL,          -- tháng 9 = 1 ... tháng 8 = 12
    fiscal_quarter integer NOT NULL,
    fiscal_quarter_label text NOT NULL      -- FY2023 Q1
);

INSERT INTO dwh.dim_date
WITH
calendar AS (
    SELECT DATE '2022-01-01' + day_offset AS full_date
    FROM generate_series(0, DATE '2026-12-31' - DATE '2022-01-01') AS g(day_offset)
),
attributes AS (
    SELECT
        full_date,
        EXTRACT(YEAR FROM full_date)::integer AS calendar_year,
        EXTRACT(MONTH FROM full_date)::integer AS calendar_month,
        EXTRACT(QUARTER FROM full_date)::integer AS calendar_quarter,
        EXTRACT(ISODOW FROM full_date)::integer AS day_of_week,
        EXTRACT(WEEK FROM full_date)::integer AS week_of_year,
        EXTRACT(ISOYEAR FROM full_date)::integer AS iso_year,
        ((EXTRACT(MONTH FROM full_date)::integer - 9 + 12) % 12) + 1 AS fiscal_month
    FROM calendar
),
with_fiscal AS (
    SELECT *,
        CASE WHEN calendar_month >= 9 THEN calendar_year ELSE calendar_year - 1 END AS fiscal_year
    FROM attributes
)
SELECT
    TO_CHAR(full_date, 'YYYYMMDD')::integer AS date_key,
    full_date,
    DATE_TRUNC('month', full_date)::date AS month_start_date,
    DATE_TRUNC('week', full_date)::date AS week_start_date,
    calendar_year,
    calendar_quarter,
    calendar_month,
    EXTRACT(DAY FROM full_date)::integer AS day_of_month,
    day_of_week,
    (ARRAY['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'])[day_of_week] AS day_name,
    week_of_year,
    iso_year,
    day_of_week IN (6, 7) AS is_weekend,
    calendar_year * 100 + calendar_month AS year_month_key,
    (ARRAY['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'])[calendar_month] || ' ' || calendar_year AS month_label,
    (ARRAY['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'])[calendar_month] AS month_name,
    'Q' || calendar_quarter || '/' || calendar_year AS quarter_label,
    'H' || CASE WHEN calendar_month <= 6 THEN 1 ELSE 2 END || '/' || calendar_year AS half_year_label,
    'W' || LPAD(week_of_year::text, 2, '0') || '/' || iso_year AS week_label,
    fiscal_year,
    'FY' || fiscal_year AS fiscal_year_label,
    fiscal_month,
    ((fiscal_month - 1) / 3) + 1 AS fiscal_quarter,
    'FY' || fiscal_year || ' Q' || (((fiscal_month - 1) / 3) + 1) AS fiscal_quarter_label
FROM with_fiscal
ORDER BY full_date;