-- dim_employees · Nhân viên, giữ lịch sử vùng/nhóm/trạng thái theo SCD Type 2.
-- Nguồn: SRC07 sheet v1 (đầu năm, hiệu lực 01/01/2024), sheet v2 (điều chỉnh, hiệu lực 01/07/2024) và Change_Log.
--
-- Quy tắc:
--   * Không đổi giữa v1 và v2 → 1 dòng, hiệu lực 01/01/2024 → 31/12/9999.
--   * Đổi vùng, nhóm, trạng thái hoặc chức danh → dòng cũ đóng ngày trước ngày hiệu lực trong Change_Log
--     (30/06/2024), dòng mới mở từ 01/07/2024. resign_date được giữ để tra cứu ngày nghỉ thực tế.
--   * Thuộc tính không theo dõi lịch sử (tên, email, điện thoại) lấy bản mới nhất (SCD Type 1).
--   * Dòng employee_key = -1 "Không xác định" cho mã không tìm thấy.
-- Kết quả với dữ liệu 2024: 114 nhân viên + 13 thay đổi = 127 dòng, cộng 1 dòng Unknown.

DROP TABLE IF EXISTS dwh.dim_employees CASCADE;

CREATE TABLE dwh.dim_employees AS
WITH
v1 AS (SELECT * FROM staging.stg_employee_master WHERE version = 'v1'),
v2 AS (SELECT * FROM staging.stg_employee_master WHERE version = 'v2'),
change_log AS ( -- ngày hiệu lực và loại thay đổi theo Change_Log
    SELECT DISTINCT ON (employee_id) employee_id, change_type, effective_date
    FROM staging.stg_employee_change_log
    ORDER BY employee_id, effective_date
),
changed AS ( -- nhân viên có thuộc tính theo dõi lịch sử khác nhau giữa v1 và v2
    SELECT
        v2.employee_id,
        COALESCE(cl.effective_date, v2.effective_date) AS change_date,
        COALESCE(cl.change_type, 'Thay đổi khác') AS change_type
    FROM v1
    JOIN v2 USING (employee_id)
    LEFT JOIN change_log AS cl USING (employee_id)
    WHERE (v1.region, v1.team, v1.status, v1."position")
          IS DISTINCT FROM (v2.region, v2.team, v2.status, v2."position")
),
history AS (
    -- Dòng thuộc tính đầu năm (v1); đóng lại trước ngày thay đổi nếu có thay đổi.
    SELECT v1.employee_id, v1."position", v1.region, v1.team, v1.status,
           'Ban đầu'::text AS change_type,
           v1.effective_date AS effective_from,
           COALESCE(c.change_date - 1, DATE '9999-12-31') AS effective_to
    FROM v1
    LEFT JOIN changed AS c USING (employee_id)

    UNION ALL

    -- Dòng thuộc tính sau điều chỉnh (v2), chỉ cho người có thay đổi.
    SELECT v2.employee_id, v2."position", v2.region, v2.team, v2.status,
           c.change_type, c.change_date, DATE '9999-12-31'
    FROM v2
    JOIN changed AS c USING (employee_id)

    UNION ALL

    -- Nhân viên chỉ có ở v2 (vào làm sau đầu năm) — dữ liệu 2024 không có trường hợp này.
    SELECT v2.employee_id, v2."position", v2.region, v2.team, v2.status,
           'Vào làm', v2.effective_date, DATE '9999-12-31'
    FROM v2
    WHERE NOT EXISTS (SELECT 1 FROM v1 WHERE v1.employee_id = v2.employee_id)
),
latest AS ( -- thuộc tính SCD1 lấy từ phiên bản mới nhất
    SELECT DISTINCT ON (employee_id) *
    FROM staging.stg_employee_master
    ORDER BY employee_id, effective_date DESC
)
SELECT
    ROW_NUMBER() OVER (ORDER BY h.employee_id, h.effective_from) AS employee_key,   -- khóa thay thế 1, 2, 3...
    h.employee_id,
    l.full_name,
    h.employee_id || ' · ' || l.full_name AS employee_label,       -- EMP1001 · Hồ Thị Bình
    l.gender,
    l.date_of_birth,
    l.join_date,
    h."position",
    CASE h."position"
        WHEN 'Area Manager' THEN 'Quản lý vùng'
        WHEN 'Sales Supervisor' THEN 'Giám sát (trưởng nhóm)'
        ELSE 'Nhân viên kinh doanh'
    END AS position_group,                                          -- Nhân viên kinh doanh / Giám sát / Quản lý vùng
    h.region,
    h.team,
    l.email,
    l.phone,
    h.status,
    l.resign_date,
    l.transfer_note,
    h.change_type,                                                  -- Ban đầu / Chuyển vùng / Nghỉ việc
    h.effective_from,
    h.effective_to,
    h.effective_to = DATE '9999-12-31' AS is_current
FROM history AS h
JOIN latest AS l USING (employee_id);

-- Dòng Unknown.
INSERT INTO dwh.dim_employees (
    employee_key, employee_id, full_name, employee_label, "position", position_group,
    region, team, status, change_type, effective_from, effective_to, is_current
)
VALUES (-1, 'UNKNOWN', 'Không xác định', 'Không xác định', 'Không xác định', 'Không xác định',
        'Không xác định', 'Không xác định', 'Unknown', 'Không xác định',
        DATE '1900-01-01', DATE '9999-12-31', TRUE);

ALTER TABLE dwh.dim_employees
    ADD PRIMARY KEY (employee_key),
    ADD UNIQUE (employee_id, effective_from),
    ADD CHECK (effective_to >= effective_from),
    ALTER COLUMN employee_id SET NOT NULL,
    ALTER COLUMN effective_from SET NOT NULL,
    ALTER COLUMN effective_to SET NOT NULL,
    ALTER COLUMN is_current SET NOT NULL;
