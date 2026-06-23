# Jenkins 快速体验指南（Windows · 零基础）

> 目标：在本机搭一个 Jenkins，跑通本项目的 CI 流水线（pytest 接口测试 + 前端构建）。  
> 预计耗时：**30～60 分钟**（含下载安装）。

---

## 一、Jenkins 是什么？和 GitHub Actions 的关系

| | GitHub Actions | Jenkins |
|---|----------------|---------|
| 是什么 | GitHub 自带的 CI 服务 | **独立安装的 CI 服务器**（企业里很常见） |
| 跑在哪 | GitHub 云端 | 通常公司内网 / 你自己的电脑 |
| 配置 | 仓库里 `.github/workflows/*.yml` | 网页界面 + 仓库里 `Jenkinsfile` |
| 触发 | push / PR 自动 | 手动点、定时、或 webhook 监听 Git push |

**本项目现状**：
- GitHub Actions：`.github/workflows/ci.yml`（已在用）
- Jenkins：`Jenkinsfile`（本指南新增，内容与之对应）

两者可以**并存**：Actions 继续用，Jenkins 用来学习和体验企业常见工具。

---

## 二、安装前准备（本机需已有）

Jenkins 本身只负责「调度命令」，**不会**帮你装 Java/Python。请先确认：

```powershell
java -version      # 需要 17（或 11+）
mvn -version
python --version   # 需要 3.10+
pip --version
node --version     # 需要 18+
npm --version
git --version
```

缺哪个就用 winget 装，例如：

```powershell
winget install EclipseAdoptium.Temurin.17.JDK
winget install Apache.Maven
winget install Python.Python.3.12
winget install OpenJS.NodeJS.LTS
winget install Git.Git
```

装完**重开终端**再验证。

---

## 三、安装 Jenkins（Windows）

### 方式 A：安装包（最直观，推荐新手）

1. 打开 [https://www.jenkins.io/download/](https://www.jenkins.io/download/)
2. 下载 **Windows (LTS)** 安装包（`.msi`）
3. 双击安装，一路 Next
4. **重要：端口设置**
   - Jenkins 默认端口 **8080**
   - 本项目 Spring Boot 也用 **8080**
   - 安装时把 Jenkins 端口改成 **8081**（或 9090）

5. 安装完成后 Jenkins 会作为 Windows 服务自动启动

### 方式 B：winget

```powershell
winget install Jenkins.LTS
```

若装完占用了 8080，需改端口（见下文「常见问题」）。

---

## 四、第一次打开 Jenkins（解锁 + 初始化）

### 1. 浏览器访问

```text
http://localhost:8081
```

（若你用的是 8080，则 `http://localhost:8080`）

### 2. 获取初始管理员密码

安装程序会显示密码文件路径，一般在：

```text
C:\Program Files\Jenkins\secrets\initialAdminPassword
```

PowerShell 查看：

```powershell
Get-Content "C:\Program Files\Jenkins\secrets\initialAdminPassword"
```

复制密码 → 粘贴到 Jenkins 解锁页 → **Continue**

### 3. 安装插件

选 **Install suggested plugins**（安装推荐插件），等 2～5 分钟。

### 4. 创建管理员账号

自己设用户名/密码/邮箱 → **Save and Continue**

### 5. Jenkins URL

保持默认 → **Save and Finish** → **Start using Jenkins**

---

## 五、创建第一个 Pipeline 任务（核心步骤）

### 1. 新建任务

首页 → **New Item（新建任务）**

- 名称：`CourseDesignation-CI`
- 类型选 **Pipeline**
- 点 **OK**

### 2. 配置 Pipeline

在 **Pipeline** 区域：

| 字段 | 填什么 |
|------|--------|
| Definition | **Pipeline script from SCM** |
| SCM | **Git** |
| Repository URL | `https://github.com/liiuxiang98/CourseDesignation.git` |
| Branch | `*/main` |
| Script Path | `Jenkinsfile` |

其他保持默认 → **Save**

> **注意**：需要先把含 `Jenkinsfile` 的改动 push 到 GitHub，Jenkins 才能拉到文件。  
> 若还没 push，可临时用 **Pipeline script** 把 `Jenkinsfile` 内容粘贴进去先跑通。

### 3. 手动触发第一次构建

回到任务页 → 左侧 **Build Now（立即构建）**

### 4. 看结果

- 左侧 **Build History** 出现 `#1`
- 点进去 → 左侧 **Console Output（控制台输出）** 看完整日志
- 蓝色球 = 成功，红色 = 失败

---

## 六、Pipeline 会做什么（和 GitHub Actions 对照）

```text
Stage 1  Checkout        →  从 GitHub 拉代码
Stage 2  Verify Tools    →  检查 java/mvn/python/node 是否可用
Stage 3  Backend Tests   →  pip install + pytest（自动起后端）
Stage 4  Frontend Build  →  cd frontend && npm ci && npm run build
```

对应 GitHub Actions 里的两个 Job：`Backend Tests` + `Frontend Build`。

---

## 七、快速体验 checklist（按顺序打勾）

```text
□ 本机 java / mvn / python / node / git 都能用
□ Jenkins 安装完成，端口不与 Spring Boot 冲突（建议 8081）
□ 浏览器能打开 Jenkins 并完成解锁、装插件、建管理员
□ 新建 Pipeline 任务，指向 GitHub 仓库 + Jenkinsfile
□ 点 Build Now，Console Output 全绿
□ 故意改坏一条测试 → 再构建 → 看到失败变红（体验 CI 门禁）
```

---

## 八、常见问题

### 1. Jenkins 和 Spring Boot 都占 8080

改 Jenkins 端口：

1. 打开 `C:\Program Files\Jenkins\jenkins.xml`
2. 找到 `<arguments>` 里的 `--httpPort=8080`，改成 `--httpPort=8081`
3. 服务管理器里重启 **Jenkins** 服务

### 2. Pipeline 里 `python` / `mvn` 找不到

Jenkins 服务运行的账号可能没有你终端里的 PATH。

**快速修法**：Manage Jenkins → **System** → **Environment variables**  
添加例如：

| 变量 | 值（按你本机实际路径改） |
|------|--------------------------|
| PATH | `C:\Program Files\Eclipse Adoptium\jdk-17\bin;C:\Program Files\Apache\maven\bin;...` |

或在 Jenkins 全局工具配置里指定 JDK / Git 路径。

改完重启 Jenkins 再 Build。

### 3. `pytest` 超时或 Maven 下载很慢

首次构建 Maven 要下载依赖，**5～10 分钟**正常。`Jenkinsfile` 已设 30 分钟超时。

### 4. 私有仓库拉不下来

Pipeline → Git → **Credentials** 添加 GitHub 用户名 + Personal Access Token。

### 5. 想 push 代码自动触发 Jenkins

进阶步骤（体验完手动构建后再做）：

1. Manage Jenkins → **Plugins** → 装 **GitHub plugin**
2. GitHub 仓库 Settings → Webhooks → 填 Jenkins 地址
3. Pipeline 里加 `triggers { githubPush() }` 或使用 **GitHub hook trigger**

---

## 九、和简历/面试怎么说

> 个人项目同时使用 **GitHub Actions** 与 **Jenkins Pipeline（Jenkinsfile）** 实现 CI：Push/手动触发后自动执行 pytest 接口回归与前端构建，理解 GitHub 云 CI 与企业内 Jenkins 的对应关系。

---

## 十、下一步（体验完基础后再做）

1. 加 **Allure 报告** 归档到 Jenkins（`publishHTML` 或 Artifact）
2. 加 **定时构建**（`cron('H 2 * * *')` 每天凌晨）
3. 加 **Multibranch Pipeline**（每个 feature 分支自动一条流水线）
4. 加 **E2E** Stage（Playwright，参考 `e2e.yml`）

---

## 附：Jenkins 核心概念（5 个词）

| 词 | 含义 |
|----|------|
| **Job / Item** | 一条流水线任务 |
| **Build** | 某次具体执行（#1、#2…） |
| **Stage** | 流水线里的阶段（Checkout、Test…） |
| **Agent** | 在哪台机器上跑（本机就是 `agent any`） |
| **Jenkinsfile** | 流水线脚本，放在 Git 仓库里（Infrastructure as Code） |
