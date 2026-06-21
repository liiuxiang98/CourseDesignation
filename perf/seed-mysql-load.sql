-- ============================================================
-- MySQL 压测造数（一次性执行，约 1.1 万学生 + 4.4 万成绩）
-- 库名：liuxianglitian（与 application.yml 一致）
-- 用法：mysql -uroot -p < perf/seed-mysql-load.sql
--       或 .\perf\seed-mysql.ps1
-- ============================================================

USE liuxianglitian;

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- 1. 课程（与前端 courses.js 一致）
INSERT IGNORE INTO courses (course_id, course_name) VALUES
(1, '高等数学'),
(2, '大学英语'),
(3, '计算机基础'),
(4, '数据结构');

-- 2. 清理上次压测数据（保留学号 1000 及以下非压测学生，仅清理 1001~11000）
DELETE FROM scores WHERE student_id BETWEEN 1001 AND 11000;
DELETE FROM students WHERE student_id BETWEEN 1001 AND 11000;

-- 3. 批量插入学生 1001 ~ 11000（MySQL 8 递归 CTE，比循环快很多）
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
    CONCAT('138', LPAD(CAST(n AS CHAR), 8, '0'))
FROM nums;

-- 4. 为学号 1000~11000 重建成绩（每人 4 门课）
DELETE FROM scores WHERE student_id BETWEEN 1000 AND 11000;

INSERT INTO scores (student_id, course_id, score)
SELECT s.n, c.course_id, 60 + ((s.n + c.course_id) % 40)
FROM (
    WITH RECURSIVE nums AS (
        SELECT 1000 AS n
        UNION ALL
        SELECT n + 1 FROM nums WHERE n < 11000
    )
    SELECT n FROM nums
) AS s
CROSS JOIN (
    SELECT 1 AS course_id
    UNION ALL SELECT 2
    UNION ALL SELECT 3
    UNION ALL SELECT 4
) AS c;

-- 5. 压测常用索引（已存在则跳过）
SET @idx_scores := (
    SELECT COUNT(*) FROM information_schema.statistics
    WHERE table_schema = DATABASE() AND table_name = 'scores' AND index_name = 'idx_scores_student_id'
);
SET @sql_scores := IF(@idx_scores = 0,
    'CREATE INDEX idx_scores_student_id ON scores(student_id)',
    'SELECT ''idx_scores_student_id exists''');
PREPARE stmt FROM @sql_scores;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @idx_name := (
    SELECT COUNT(*) FROM information_schema.statistics
    WHERE table_schema = DATABASE() AND table_name = 'students' AND index_name = 'idx_students_name'
);
SET @sql_name := IF(@idx_name = 0,
    'CREATE INDEX idx_students_name ON students(student_name)',
    'SELECT ''idx_students_name exists''');
PREPARE stmt FROM @sql_name;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET FOREIGN_KEY_CHECKS = 1;

-- 6. 验证
SELECT COUNT(*) AS student_total FROM students;
SELECT COUNT(*) AS perf_student_count FROM students WHERE student_id BETWEEN 1001 AND 11000;
SELECT COUNT(*) AS score_total FROM scores;
SELECT COUNT(*) AS perf_score_count FROM scores WHERE student_id BETWEEN 1000 AND 11000;
SELECT student_id, student_name FROM students WHERE student_id IN (1000, 5000, 11000);
SELECT student_id, COUNT(*) AS course_cnt FROM scores WHERE student_id = 5000 GROUP BY student_id;
