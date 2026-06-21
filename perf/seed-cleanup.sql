-- 清理压测造数（保留学号 1000 原始种子数据，删除 1001~11000）
USE liuxianglitian;

DELETE FROM scores WHERE student_id BETWEEN 1001 AND 11000;
DELETE FROM students WHERE student_id BETWEEN 1001 AND 11000;

SELECT COUNT(*) AS student_count FROM students;
SELECT COUNT(*) AS score_count FROM scores;
