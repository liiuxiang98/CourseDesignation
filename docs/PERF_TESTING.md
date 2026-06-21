# 压测完整流程（含人工 Review 检查点）

本文档描述：**MySQL 造数 → 启动服务 → JMeter 压测 → 结果 review → 报告归档** 的标准流程。

---

## 一、文件清单

```text
perf/
  run-seed.ps1                 # 一键造数 + 验证
  seed-load-data.sql           # 造数 SQL（10000 学生 + 成绩）
  seed-cleanup.sql             # 清理压测数据
  seed-verify.sql              # 造数后人工核对
  run-jmeter.ps1               # 命令行压测 + HTML 报告
  jmeter/
    get-student-baseline.jmx       # GET /getStudent
    list-grade-baseline.jmx        # GET /list/grade
    list-grade-name-baseline.jmx   # GET /list/grade/name
    list-grade-chart-baseline.jmx  # GET /list/grade/chart
    mixed-read-baseline.jmx        # 混合读 70/20/8/2
  results/                     # 压测产物（已 gitignore）
docs/
  JMETER_SETUP.md              # JMeter 入门教程
  PERF_TESTING.md              # 本文档
src/main/resources/
  application-perf.yml         # 压测专用：关闭 SQL debug
```

---

## 二、标准流程（每次压测前）

### ✅ Review 点 1：MySQL 造数

```powershell
cd "C:\Users\刘湘\Desktop\CourseDesignation"
.\perf\run-seed.ps1
```

**人工核对输出（必须 review）：**

| 指标 | 期望值 |
|------|--------|
| students_total | ≈ **10001** |
| scores_total | ≈ **40004** |
| perf_students_1001_11000 | **10000** |
| match_count（姓名含「压测」） | ≈ **10000** |
| 学号 1000/5000/11000 的 score_count | 各 **4** |

仅验证不造数：`.\perf\run-seed.ps1 -VerifyOnly`  
清理压测数据：`.\perf\run-seed.ps1 -CleanupOnly`

---

### ✅ Review 点 2：后端以 perf 配置运行

```powershell
mvn spring-boot:run "-Dspring-boot.run.profiles=perf"
```

或在 IDEA：**Active profiles = `perf`**

**核对：**

```powershell
curl "http://localhost:8080/getStudent?studentId=5000"
curl "http://localhost:8080/list/grade/name?studentName=压测"
```

- 第一个应返回 `code:1` 和学生信息  
- 第二个应返回较大 `data` 数组（模糊命中多条）

**不要**在未关 SQL 日志的情况下做正式压测结论对比。

---

### ✅ Review 点 3：JMeter 执行

**GUI（调试/演示）：** 打开 `perf/jmeter/*.jmx`，建议参数：

| 参数 | 试跑 | 正式 |
|------|------|------|
| 线程数 | 5 | 20 |
| Ramp-Up | 5s | 10s |
| 循环 | 10 | 50 |

**命令行（出报告）：**

```powershell
.\perf\run-jmeter.ps1 -Plan get-student
.\perf\run-jmeter.ps1 -Plan list-grade
.\perf\run-jmeter.ps1 -Plan list-grade-name
.\perf\run-jmeter.ps1 -Plan list-grade-chart
.\perf\run-jmeter.ps1 -Plan mixed-read
.\perf\run-jmeter.ps1 -Plan all
```

随机学号范围已调整为 **1000~11000**（与造数一致）。

---

### ✅ Review 点 4：结果判定

打开 `perf/results/html-report-<接口名>/index.html` 或 JMeter 聚合报告。

| 指标 | 通过标准（建议） |
|------|------------------|
| 错误 % | **0%** |
| #样本 | 与线程×循环一致（如 1000） |
| 平均 / P90 | 记录数值，造数前后对比 |
| 吞吐量 | 记录 req/s |

**预期趋势（造数后）：**

1. `GET /getStudent` — 单表，通常最快  
2. `GET /list/grade` — JOIN，略慢  
3. `GET /list/grade/chart` — 三表 JOIN 统计  
4. `GET /list/grade/name` — `LIKE '%压测%'`，**通常最慢**  
5. `mixed-read` — 混合场景综合表现

若模糊查询 P90 明显高于前两者，可在报告中写「定位到模糊查询为性能热点」。

---

### ✅ Review 点 5：报告归档（答辩/简历）

将以下信息记入 `perf/results/perf-report-notes.txt`（自建）或实验报告：

```text
日期：
数据量：10001 商品 / 40004 订单明细
环境：本机 Windows，Java 17，MySQL 8，perf profile
并发：20，循环 50，Ramp-Up 10s

| 接口 | 平均ms | P90 | 吞吐量 | 错误率 |
| getStudent | | | | |
| list/grade | | | | |
| list/grade/chart | | | | |
| mixed-read | | | | |

结论：
```

---

## 三、五个压测场景说明

| 脚本 | 接口 | 压测重点 |
|------|------|----------|
| get-student-baseline.jmx | GET /getStudent?studentId=随机 | 单表主键查询（商品详情） |
| list-grade-baseline.jmx | GET /list/grade?studentId=随机 | 两表 JOIN（订单列表） |
| list-grade-name-baseline.jmx | GET /list/grade/name?studentName=压测 | 三表 JOIN + LIKE 模糊 |
| list-grade-chart-baseline.jmx | GET /list/grade/chart?studentId=随机 | 三表 JOIN（销售统计） |
| mixed-read-baseline.jmx | 70/20/8/2 混合 | 模拟读多写少流量 |

---

## 四、常见问题

| 问题 | 处理 |
|------|------|
| 造数后 getStudent 仍快、模糊查询慢 | 正常，说明压测有效 |
| list/grade/name 超时 | jmx 已将 response_timeout 设为 30s；可先减线程 |
| 错误率 > 0 | 察看结果树；多为后端未启动或断言失败 |
| 想重新造数 | `run-seed.ps1 -CleanupOnly` 后再 `run-seed.ps1` |

---

## 五、与简历的对应写法

> 使用 JMeter 设计 5 个压测场景（4 类单接口 + 混合读 70/20/8/2），MySQL 造数 1 万+ 商品、4 万+ 订单明细，对比单表/JOIN/模糊搜索性能差异，错误率 0%。
