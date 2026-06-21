-- 造数结果人工核对清单（执行后逐项 review）
USE liuxianglitian;

SELECT 'students_total' AS metric, COUNT(*) AS value FROM students
UNION ALL
SELECT 'scores_total', COUNT(*) FROM scores
UNION ALL
SELECT 'perf_students_1001_11000', COUNT(*) FROM students WHERE student_id BETWEEN 1001 AND 11000
UNION ALL
SELECT 'seed_student_1000', COUNT(*) FROM students WHERE student_id = 1000;

-- 抽样：学号 1000、5000、11000 应有成绩
SELECT s.student_id, s.student_name, COUNT(sc.score_id) AS score_count
FROM students s
LEFT JOIN scores sc ON s.student_id = sc.student_id
WHERE s.student_id IN (1000, 5000, 11000)
GROUP BY s.student_id, s.student_name;

-- 模糊查询压测抽样：姓名含「压测」应命中大量记录
SELECT COUNT(DISTINCT st.student_id) AS match_count
FROM students st
WHERE st.student_name LIKE '%压测%';
