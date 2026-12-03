# AGENTS.md 与 skill 冲突审计（2026-12-03）

## 范围与方法

- 审计对象：`~/.agents/skills` 下 90 个 `SKILL.md` 及其 references；`~/.config/opencode/AGENTS.md` 当前 110 行。
- 方法：按 AGENTS.md 的每条规则做 `rg` 命中，再逐条读上下文；只记录能定位到文件和行的冲突。
- 行号以 2026-12-03 为准，后续编辑可能漂移。
- 状态：已修复 / 待处理 / 需决策。

## 已修复：PR body 规则

- 原冲突：AGENTS.md 要求以 "This PR..." 开头，不要 `## Summary`，不要 test plan；`pr` skill 以 `## Summary` 开头，并要求 Evidence 和 Merge Danger。
- 处理：AGENTS.md:53 现在允许 `pr` skill 模板覆盖 PR/MR body 一节和 no-bold；AGENTS.md:54 保留兜底规则。
- `git-workflow` 已改为引用 `pr` skill：`SKILL.md:155`、`SKILL.md:306-310`；`references/git-pr-preparation.md:3`、`:436`、`:440`、`:561`。旧的 Summary/Testing/Test Plan 模板已删除。
- 结论：PR body 的格式只有一个来源，即 `pr` skill；`git-workflow` 只负责分支、commit、push 和自检。

## 已修复：TOML 规则

- AGENTS.md:76 已收窄：新配置用 JSONC，存量 `wrangler.toml` 按原样读写，不新建、不并存。
- `durable-objects/references/workers.md:50-70` 的 TOML alternative 不再算冲突，它覆盖的是存量 TOML 项目。
- 官方配置页说明两种格式都受支持，JSONC 是新项目推荐，部分新功能只支持 JSON。

## 已修复：cf/Wrangler 窄例外

- AGENTS.md:75 现在允许 cf 不支持的命令用 `npx wrangler <command>`，仅限该命令，并显式指定目标。
- cf 项目中，Wrangler-only 的配置和类型命令改用 `cf workers types` 和 `cloudflare.config.ts`；不新增 Wrangler 配置，也不用 Wrangler 做 `dev`、`build`、`deploy`。
- 这样 `cf-cli:83-88`、`basin:24`、`flagship:33`、`artifacts:28`、`agents-sdk/references/configuration.md:57`、`cloudflare-email-service:27-29`、`durable-objects:29`、`workers-best-practices/references/configuration.md:39-41`、`turnstile-spin:335` 的 Wrangler 示例都被这条规则覆盖。

## 已修复：包管理器规则

- AGENTS.md:6-8 不再写 `pnpm` not `npm`，改为按 lockfile 选：`pnpm-lock.yaml`、`package-lock.json`、`yarn.lock`、`bun.lockb`；新项目默认 pnpm。
- 一次性 CLI 按项目分：pnpm 项目用 `pnpm dlx`，npm 项目用 `npx`；项目里已安装的工具用 `pnpm exec`/`npx`。
- 这样 `agents-sdk`、`cf-cli` 等硬编码 npm 的示例在 npm 项目里不再算冲突；剩余问题是这些 skill 没有先检测 lockfile。

## 待处理：会直接改变行为

编号保留原审计顺序，已修复项不再重新编号。

-   1. `web-perf` 使用 Chrome DevTools MCP。`web-perf/SKILL.md:18-29` 给出 `chrome-devtools-mcp` 配置，`:42-49` 和 `:64-100` 的流程使用 `navigate_page`、`performance_start_trace` 等工具。AGENTS.md:86-87 要求优先 `agent-browser`/`plwr`，未经要求不用 Chrome DevTools MCP。另有 `lighthouse-performance-skills` 走 CLI，说明 AGENTS.md:88 的“API/CLI 能做就不开浏览器”也适用。建议：改 skill，改用 agent-browser/plwr，或把 MCP 路径降为仅在用户明确要求时使用。

-   5. `find-skills` 全局安装。`find-skills/SKILL.md:95-103` 默认 `npx skills add ... -g -y`；AGENTS.md:82 要求项目本地放 `.agents/skills/<name>/`，AGENTS.md:29 要求添加依赖前先确认。`-y` 跳过确认。建议：默认项目本地安装，去掉 `-y`，或把全局安装单列为用户明确选择。

-   6. `setup-matt-pocock-skills` 改 AGENTS.md 的方式。`:76-82` 优先编辑 `CLAUDE.md`，两者都不存在时问用户建哪个；AGENTS.md:109 要求每个项目都要有 AGENTS.md 且不用问。`:86-102` 往 AGENTS.md 里加 `###` 子标题，AGENTS.md:62 禁止 H2 以下标题。建议：始终创建或编辑 AGENTS.md；把 `###` 子标题改成 H2，或改成列表。

## 待处理：工具与流程

-   7. skill 未先检测 lockfile。`setup-pre-commit/SKILL.md:19` 不确定时默认 npm，`:32,42-44,79` 检测到 pnpm 后仍用 `npx`；`migrate-to-shoehorn/SKILL.md:23,113`、`agents-sdk/SKILL.md:76-86`、`git-workflow/references/git-pr-preparation.md:193-269,530-542,609-610` 直接写 `npm`；`find-skills/SKILL.md:27-100`、`nextjs-on-cloudflare/SKILL.md:24`、`reverse-engineer-anything/SKILL.md:32-66` 的一次性 CLI 直接写 `npx`。AGENTS.md:6-8 现在要求按 lockfile 选：pnpm 项目用 `pnpm`/`pnpm dlx`，npm 项目用 `npm`/`npx`。建议：这些 skill 先检测 lockfile，再决定命令。

-   8. rg/sd。`git-workflow/references/git-pr-preparation.md:541` 用 grep；`git-workflow/references/git-troubleshooting.md:516,741,573` 用 grep/sed；`migrate-to-shoehorn/SKILL.md:114` 用 `grep -r`。AGENTS.md:5 要求 rg/sd。建议：批量替换。

-   9. uv/python3。`ui-ux-pro-max/SKILL.md:14,80`、`diagram-design/references/export.md:34,291-299`、`turnstile-spin/SKILL.md:214-231` 直接调 `python3`；`prototype/SKILL.md:22` 的任务运行示例写 `python <path>`。AGENTS.md:8 要求 uv/ruff/uv run。部分 skill 是 stdlib 单文件脚本，可能是有意例外；建议逐项确认，至少对新脚本用 `uv run`。

-   10. commit/lint。`setup-pre-commit/SKILL.md:81-85` 直接 `Add pre-commit hooks...` 并 stage all，没有语义前缀；`implement/SKILL.md:13-17` 提交前只跑 typecheck 和 tests，不跑 lint；`scaffold-exercises/SKILL.md:8` 只说 `git commit`。AGENTS.md:34,39,93 要求 lint、语义前缀、提交前扫 secret。建议：提交前补 lint 和 secret 扫描，提交信息用语义前缀。

## 待处理：风格与产物

-   11. em dash。`humanizer/SKILL.md:203` 允许作者样本有 em dash 时照用；`humanizer-zh/SKILL.md:136-142` 明确保留中文破折号。AGENTS.md:63 是 never。建议：确认规则是否只管英文；如果管所有语言，改掉这两个例外。

-   12. bold/H3。`writing-shape/SKILL.md:65` 推荐 prose with bold leads；`project-quote/SKILL.md:289-399` 的交付文档用 `###` 和 bold；`seo-audit/references/report-template.md:100,115` 用 `###`。AGENTS.md:62 禁止。建议：先确认 style guide 是只管聊天/PR，还是管所有 Markdown 交付物；如果只管前者，这条不算硬冲突。

-   13. 报告写进 repo。`lighthouse-performance-skills/SKILL.md:30-32` 把 `reports/` 写进项目；AGENTS.md:35 要求一次性验证放 repo 外。建议：默认写到 `~/.cache` 或 `/tmp/opencode`，除非用户指定。

-   14. API/CLI 优先。`git-workflow/references/git-pr-preparation.md:398-401` 提供手动 GitHub/GitLab 网页建 PR；`find-skills/SKILL.md:43-45` 先让看 skills.sh 排行榜再跑 CLI。AGENTS.md:98 要求能用 API/CLI 就不用网页。建议：删掉手动网页步骤，或标为最后兜底；`find-skills` 直接跑 `npx skills find`。

-   15. 禁用词出现在 skill 正文。`writing-for-agents/SKILL.md:52` 用 `exhaustive`；`postgres-pro/references/extensions.md:384` 用 `comprehensive`。AGENTS.md:61 要避免这些词。建议：这是措辞泄漏，不是行为冲突；有空再改。

## 没有发现

- secrets：没有硬编码 key；`workers-best-practices` 和 `agents-sdk` 都说用 secrets。
- `--no-verify`：没有命中。
- push main：没有 skill 要求直接推 main；`git-workflow` 推 topic 分支，`git tmg` 只在本地 merge。
- `find`/`ls`/`make`/`pip`：没有真实 shell 用法，`pip` 零命中，`make` 多半是 "make sure"。
- Cloudflare CLI：`wrangler/SKILL.md:8` 和 `cloudflare/SKILL.md:12-17` 的 CLI 选择本身是对的；`workers-development/SKILL.md:14-16` 和 `cloudflare-app-bootstrap/SKILL.md:23-25` 也同时支持 cf 和 Wrangler。Wrangler 回退由 AGENTS.md:75 的窄例外和翻译规则覆盖。
- 审计产物位置：`seo-audit` 和 `security-audit` 明确要求输出目录在 repo 外，符合 AGENTS.md:35；只有 `lighthouse-performance-skills` 例外。

## 建议顺序

- P0：先处理 1、5、6。cf/Wrangler 已在“已修复”一节处理。
- P1：7、8、9、10。机械替换为主，可以批量做。
- P2：11、12、13、14、15。先确认 style guide 的适用范围，再决定改不改。
- 已修复：原 PR body 冲突，见“已修复”一节。

## 附：关键文件

- 全局规则：`~/.config/opencode/AGENTS.md`
- PR body 模板：`~/.agents/skills/pr/SKILL.md`
- Git 工作流：`~/.agents/skills/git-workflow/SKILL.md`
- Git PR 准备：`~/.agents/skills/git-workflow/references/git-pr-preparation.md`
- 浏览器性能：`~/.agents/skills/web-perf/SKILL.md`
- Cloudflare CLI：`~/.agents/skills/cf-cli/SKILL.md`
