# RuyiHermesAgent（如意智能体）

北京科技大学 2026 年生产实习项目。本项目基于 Nous Research 开源的
[Hermes Agent](https://github.com/NousResearch/hermes-agent) 进行桌面化集成与运行验证，提供
Python Agent 核心、Electron 原生桌面界面、终端界面、Web 管理界面以及多平台消息网关。

本仓库用于记录生产实习期间完成的环境搭建、源码分析、DeepSeek 模型接入、macOS
桌面端启动验证和 Windows 绿色版构建流程整理。

## 项目功能

- 基于大语言模型完成对话、任务规划和工具调用
- 支持文件、终端、浏览器、搜索、记忆和技能系统
- 支持 CLI、TUI、Web 与 Electron 桌面端
- 支持 DeepSeek、OpenAI-compatible、OpenRouter 等模型服务
- 支持 Telegram、Discord、Slack 等消息平台网关
- 支持 macOS、Windows 与 Linux 桌面构建
- 支持 Windows 单文件绿色便携版

## 系统架构

```text
React + Vite 桌面界面
        │
        ▼
Electron 主进程
        │ 启动本地后端
        ▼
hermes serve（JSON-RPC / WebSocket）
        │
        ▼
Python Hermes Agent 核心
        │
        ├── 模型 Provider
        ├── Tools / Skills
        ├── Memory / Sessions
        └── Gateway / Plugins
```

桌面端复用 Python Agent 核心，而不是单独实现一套推理逻辑。Electron 自动启动
`hermes serve`，React 渲染层通过本地 JSON-RPC/WebSocket 接口与 Agent 通信。

## 技术栈

| 分类 | 技术 |
| --- | --- |
| Agent 后端 | Python 3.11–3.13、FastAPI、Uvicorn、OpenAI SDK |
| 桌面端 | Electron 40、React 19、TypeScript 6、Vite 8 |
| 终端界面 | React Ink、Node.js |
| 包管理 | uv、npm workspaces |
| 数据与状态 | SQLite、YAML、JSON |
| 构建 | electron-builder |
| 测试 | pytest、Vitest、Node Test Runner |

## 本地运行环境

本项目已在以下环境完成首次启动验证：

- macOS 26.5.1，Apple Silicon ARM64
- Node.js 26.0.0
- npm 11.12.1
- uv 0.11.28
- Python 3.12.13
- Hermes Agent 0.18.2
- Electron 40.10.2

推荐使用 Node.js 22 LTS 和 Python 3.12，以获得更稳定的原生模块兼容性。

## 安装依赖

```bash
uv python install 3.12
uv sync --locked --python 3.12
npm ci
```

安装完成后，Python 环境位于项目根目录的 `.venv`。依赖目录和本机配置均已通过
`.gitignore` 排除，不会提交到 GitHub。

## 启动方式

### 命令行

```bash
source .venv/bin/activate
hermes --version
hermes
```

### 桌面开发模式

```bash
npm run dev --workspace apps/desktop
```

### macOS 图形化启动器

本机持久化版本安装为 `~/Applications/Raindrop.app`，可以在 Finder 中双击，或通过
Command + Space 搜索 **Raindrop** 启动，无需打开终端。启动器使用固定数据目录
`~/.hermes-ruyi`，并自动连接当前项目源码。

可维护的无凭据启动脚本位于：

```text
scripts/launch-raindrop.command
```

启动日志位于 `~/.hermes-ruyi/logs/launcher.log`。脚本带有单实例保护；检测到桌面端已经
运行时会激活现有 Electron 窗口，不会重复启动后端。API Key、Profile 和会话只保存在
`~/.hermes-ruyi`，不属于 Git 仓库。

自动启动器的正式数据目录禁止指向 `/tmp`。只有进行一次性、可丢弃的开发测试时，才可以显式指定临时 Hermes 主目录：

```bash
HERMES_HOME=/tmp/ruyi-hermes-desktop \
HERMES_DESKTOP_HERMES_ROOT="$PWD" \
npm run dev --workspace apps/desktop
```

启动成功时，`desktop.log` 中会出现：

```text
HERMES_BACKEND_READY port=<随机端口>
RuyiHermesAgent backend is ready. Finalizing desktop startup
```

## DeepSeek 模型配置

本项目使用 Hermes 内置的 DeepSeek provider，不需要修改业务代码，也不建议将密钥直接写入源码。

| 配置项 | 值 |
| --- | --- |
| Provider | `deepseek` |
| Base URL | `https://api.deepseek.com/v1` |
| 默认模型 | `deepseek-chat` |
| 推理模型（可选） | `deepseek-reasoner` |
| 密钥变量 | `DEEPSEEK_API_KEY` |

推荐通过桌面端首次启动向导或 `hermes model` 输入密钥。密钥由本机 Hermes 配置管理，
禁止提交到仓库、截图或实验报告中。

手动配置时，密钥仅放入 `~/.hermes/.env`：

```dotenv
DEEPSEEK_API_KEY=<在本机填写，请勿提交真实密钥>
```

非敏感模型设置位于 `~/.hermes/config.yaml`：

```yaml
model:
  provider: deepseek
  default: deepseek-chat
  base_url: https://api.deepseek.com/v1
  api_mode: chat_completions
```

仓库的 `.gitignore` 已排除 `.env`、本机 CLI 配置、会话数据库、日志和认证文件。

## 运行效果

本项目已在 Apple Silicon macOS 上完成源码部署和 Electron 桌面端运行，接入 DeepSeek API
并使用 `deepseek-chat` 完成实际对话验证。个人 Agent Profile 命名为 **Raindrop**，其配置与会话
持久化在本机 `~/.hermes-ruyi`。同时创建了 Spotlight 可搜索的 `Raindrop.app` 启动器，后续无需
打开终端即可启动桌面端。

### Raindrop 桌面端成功运行

![Raindrop desktop running on macOS](docs/images/raindrop-desktop-running.png)

### Raindrop 使用 DeepSeek 正常回复

![Raindrop responding with DeepSeek Chat](docs/images/raindrop-deepseek-chat.png)

截图仅展示课程项目运行效果，不包含 API Key、Provider 私人配置或认证信息。

## Windows 绿色版说明

课程资料中已经提供 `RuyiHermesAgent-Portable-0.1.1-x64.exe`。本次实践在 macOS 上完成源码
部署、运行和 DeepSeek 接入，**不声称在 macOS 上自行构建了 Windows EXE**。

如果后续需要独立复现 Windows 绿色版构建，应在 Windows x64 实机或虚拟机中执行：

```powershell
npm ci
npm run desktop:package:portable:win
```

输出文件：

```text
apps\desktop\release\RuyiHermesAgent-Portable-0.1.1-x64.exe
```

绿色版将运行数据存放在程序旁的 `data` 目录，不创建卸载项、快捷方式，也不注册
`hermes://` 协议。完整发布构建要求仓库具有有效 Git 提交和可访问的 GitHub remote。

## 生产实习成果

本阶段已完成：

1. 分析 Hermes Agent 的 Python、Electron、React 和网关结构。
2. 在 Apple Silicon macOS 上配置 Python、uv、Node.js 与 Electron 开发环境。
3. 使用锁文件完成 Python 和 npm 依赖安装。
4. 验证 `hermes` CLI 与 `hermes serve` 本地后端正常启动。
5. 验证 Electron 桌面端能够发现 Python runtime 并连接本地后端。
6. 梳理 DeepSeek 内置 provider、模型名称及安全配置方式。
7. 梳理 Windows 安装版和绿色便携版的构建、数据目录与验证流程。
8. 完成 Git 提交安全检查，排除密钥、虚拟环境、依赖和构建产物。

## 目录说明

```text
agent/             Agent 内部实现
apps/desktop/      Electron + React 桌面应用
apps/shared/       桌面端与 Web 端共享客户端
gateway/           消息平台网关
hermes_cli/        hermes 命令行程序
plugins/           Provider 与功能插件
providers/         模型 Provider 基础设施
skills/            内置技能
tools/             Agent 工具实现
tui_gateway/       TUI/桌面端 JSON-RPC 后端
ui-tui/            终端用户界面
web/               Web 前端
tests/             自动化测试
```

## 安全说明

- 不得提交任何真实 API Key、Token、Cookie 或账号凭据。
- 不得将 `.env`、`cli-config.yaml`、会话数据库和运行日志加入 Git。
- 发布截图前检查输入框、终端历史和系统路径。
- API Key 若曾出现在提交历史中，应立即撤销并重新生成，仅删除当前文件是不够的。

## 开源许可与致谢

本项目基于 Nous Research 的 Hermes Agent 开源项目整理，遵循仓库中的
[MIT License](LICENSE)。感谢原项目作者及社区贡献者。本仓库的生产实习说明与品牌整理不改变
原项目的版权归属。
