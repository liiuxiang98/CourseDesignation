# JMeter 压测搭建教程（一步一步）

本教程配合项目 `perf/` 目录，从零完成 **JMeter 安装 → 环境准备 → 第一个压测脚本 → 看报告**。

---

## 总览（5 步）

```text
第 1 步  安装 JMeter
第 2 步  启动后端（perf 配置，关 debug 日志）
第 3 步  （可选）MySQL 造数
第 4 步  GUI 打开脚本，先小规模试跑
第 5 步  看报告，逐步加大并发
```

---

## 第 1 步：安装 JMeter

### 方式 A：winget（推荐）

在 PowerShell 执行：

```powershell
winget install DEVCOM.JMeter --accept-package-agreements --accept-source-agreements
```

安装后**关闭并重新打开** PowerShell，验证：

```powershell
jmeter --version
```

应显示 `5.6.x`。

### 方式 B：手动下载

1. 打开 [https://jmeter.apache.org/download_jmeter.cgi](https://jmeter.apache.org/download_jmeter.cgi)
2. 下载 `apache-jmeter-5.6.3.zip`，解压到例如 `C:\tools\apache-jmeter-5.6.3`
3. 将 `C:\tools\apache-jmeter-5.6.3\bin` 加入系统 **PATH**
4. 或设置环境变量 `JMETER_HOME=C:\tools\apache-jmeter-5.6.3`

### 启动 GUI

```powershell
jmeter
```

会打开 JMeter 图形界面（不要关，后面要用）。

---

## 第 2 步：启动压测用后端

压测必须打 **真实 MySQL**，且要关掉 SQL 打印，否则结果不准。

### 2.1 确保 MySQL 已启动，库 `liuxianglitian` 可用

与 `application.yml` 中配置一致。

### 2.2 用 perf 配置启动 Spring Boot

在 IDEA 中：

- Run Configuration 增加 **Active profiles**：`perf`
- 启动 `CourseDesignationApplication`

或在项目根目录 PowerShell：

```powershell
mvn spring-boot:run "-Dspring-boot.run.profiles=perf"
```

### 2.3 验证接口通

浏览器或 PowerShell：

```powershell
curl "http://localhost:8080/getStudent?studentId=1000"
```

应返回 `"code":1` 且含 `"张三"`。

---

## 第 3 步：MySQL 造数（推荐，数据量大压测更有意义）

当前只有学号 1000 一条数据也能压，但建议造 **1000~11000** 共约 1 万学生。

在 **MySQL 客户端**（Navicat / IDEA Database / 命令行）中：

1. 进入目录 `perf/`
2. 先执行 `seed-load-data.sql`（创建存储过程）
3. 再执行：

```sql
USE liuxianglitian;
CALL seed_perf_students();
CALL seed_perf_scores();
DROP PROCEDURE IF EXISTS seed_perf_students;
DROP PROCEDURE IF EXISTS seed_perf_scores;
SELECT COUNT(*) FROM students;
SELECT COUNT(*) FROM scores;
```

期望：学生约 10001 条，成绩约 40004 条。

> 若 `student_id` 不能手动指定，告诉我表结构，我们再改脚本。

---

## 第 4 步：GUI 打开第一个压测脚本

项目已准备好脚本：

```text
perf/jmeter/get-student-baseline.jmx
```

### 4.1 打开脚本

1. 启动 `jmeter`（GUI）
2. **文件 → 打开** → 选择 `perf/jmeter/get-student-baseline.jmx`

### 4.2 认识脚本结构（左侧面板）

| 组件 | 作用 |
|------|------|
| 测试计划 | 根节点，变量 HOST=localhost, PORT=8080 |
| 线程组-20并发 | 20 个虚拟用户，10 秒 ramp-up，每人循环 50 次 |
| HTTP请求默认值 | 统一 host/port |
| 随机学号 1000-5000 | 每次请求随机学号 |
| GET /getStudent | 被压接口 |
| 断言 code=1 | 响应体须含 `"code":1` |
| 汇总报告 / 聚合报告 / 察看结果树 | 看结果 |

### 4.3 第一次试跑（建议先减小压力）

在 **线程组** 上右键 → 启用。先把参数改小：

- 线程数：`5`
- Ramp-Up：`5` 秒
- 循环次数：`10`

点击工具栏 **▶ 启动**（或 Ctrl+R）。

### 4.4 看结果

- **察看结果树**：点开单条请求，看响应是否为 JSON、`code:1`
- **汇总报告**：看 **#样本、平均值、吞吐量、错误%**
- **聚合报告**：看 **90% Line、95% Line**（接近 P90、P95）

错误率应为 **0%**。若有红色，检查后端是否在 8080、学号是否存在。

### 4.5 正式基准压测

确认无误后，改回：

- 线程数：`20`
- Ramp-Up：`10`
- 循环次数：`50`

再点 **▶ 启动**。

---

## 第 5 步：命令行压测 + HTML 报告（更像企业）

GUI 适合调试；正式出报告用命令行：

```powershell
cd "C:\Users\刘湘\Desktop\CourseDesignation"
.\perf\run-jmeter.ps1
```

完成后用浏览器打开：

```text
perf/results/html-report/index.html
```

可截图放进答辩 PPT。

---

## 指标怎么读（答辩常用）

| 指标 | 含义 | 参考（本机小项目） |
|------|------|-------------------|
| 样本 (# Samples) | 总请求数 | 20×50=1000 |
| 平均值 (Average) | 平均响应时间 ms | 通常 &lt; 100ms |
| 吞吐量 (Throughput) | 每秒处理请求数 | 越高越好 |
| 错误 % (Error %) | 失败比例 | **必须为 0** |
| 90% Line | 90% 请求在此时间内完成 | 关注 P90/P95 |

---

## 下一步扩展（做完 baseline 后）

1. **加大并发**：线程 50 → 100，观察何时错误率上升或 P95 变慢
2. **压 JOIN 查询**：复制 HTTP 请求，改为 `GET /list/grade?studentId=...`
3. **压模糊查询**：`GET /list/grade/name?studentName=压测`（通常最慢）
4. **混合场景**：线程组内多个 HTTP 请求 + **吞吐量控制器** 设 70%/20% 比例

---

## 常见问题

| 问题 | 处理 |
|------|------|
| `Connection refused` | 后端未启动或端口不是 8080 |
| 断言失败 | 学号不存在返回空；先造数或缩小随机范围到 1000 |
| 结果很慢 | 是否忘了 `perf` profile？是否 MyBatis 还在打 SQL |
| 中文乱码 | JMeter `jmeter.properties` 设 `sampleresult.default.encoding=UTF-8` |
| 找不到 jmeter 命令 | 重装后重启终端，或设 `JMETER_HOME` |

---

## 项目文件清单

```text
perf/
  jmeter/get-student-baseline.jmx   # 第一个压测脚本
  seed-load-data.sql                # 造数存储过程
  seed-load-data-run.sql            # 造数执行示例
  run-jmeter.ps1                    # 命令行 + HTML 报告
src/main/resources/application-perf.yml  # 压测专用配置
docs/JMETER_SETUP.md                # 本文档
```
