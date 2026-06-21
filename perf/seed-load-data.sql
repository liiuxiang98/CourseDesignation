-- ============================================================
-- 压测造数脚本（MySQL 8+）
-- 目标：学号 1001~11000 共 10000 学生 + 每人 4 门课成绩
-- 库名与 application.yml 一致：liuxianglitian
-- 执行：.\perf\run-seed.ps1  或在客户端 source 本目录下 seed-run.sql
-- ============================================================

USE liuxianglitian;

-- 1. 课程（与前端 courses.js 一致）
INSERT IGNORE INTO courses (course_id, course_name) VALUES
(1, '高等数学'),
(2, '大学英语'),
(3, '计算机基础'),
(4, '数据结构');

-- 2. 清理旧压测数据（不影响学号 1000）
DELETE FROM scores WHERE student_id BETWEEN 1001 AND 11000;
DELETE FROM students WHERE student_id BETWEEN 1001 AND 11000;

-- 3. 批量插入学生（递归 CTE，比逐条 INSERT 快）
INSERT INTO students (student_id, student_name, gender, birth_date, class_id, phone)
WITH RECURSIVE nums AS (
    SELECT 1001 AS n
    UNION ALL
    SELECT n + 1 FROM nums WHERE n < 11000
)
SELECT
    n,
    CONCAT('压测学生', n),
    n % 2,
    '2004-01-01',
    100 + (n % 50),
    CONCAT('138', LPAD(n, 8, '0'))
FROM nums;

-- 4. 批量插入成绩（1000~11000 每人 4 门课）
INSERT INTO scores (student_id, course_id, score)
WITH RECURSIVE nums AS (
    SELECT 1000 AS n
    UNION ALL
    SELECT n + 1 FROM nums WHERE n < 11000
)
SELECT
    n,
    c.course_id,
    60 + ((n + c.course_id * 7) % 40)
FROM nums
CROSS JOIN (
    SELECT 1 AS course_id UNION ALL
    SELECT 2 UNION ALL
    SELECT 3 UNION ALL
    SELECT 4
) c;
