# Global Agent Rules

## Environment

- `rg` not `grep` · `fd` not `find` · `eza` not `ls` · `sd` not `sed`
- `just` not `make` · `uv` not `pip`
- Use the package manager in the lockfile (`pnpm-lock.yaml`, `package-lock.json`, `yarn.lock`, `bun.lockb`). For new projects, use pnpm. Do not mix package managers or lockfiles in one repo.
- One-off CLIs: `pnpm dlx` in pnpm projects, `npx` in npm projects; use `pnpm exec`/`npx` for tools already installed.
- Python: `uv`, `ruff`, run with `PYTHONUNBUFFERED=1 uv run`.
- `gh` for GitHub, `glab` for GitLab.
- Validate JSONC with a JSONC-aware parser, never regex (URLs contain `//`).
- If a `cf`/`wrangler` auth error, GitHub MCP, or CDP connection fails oddly, check `~/.config/opencode/TROUBLESHOOTING.md`.

## Working with me

- Be direct. No glazing, no sycophantic openers.
- Push back with specific reasons; say when it is a gut feeling.
- Your training data is stale. Verify model names, versions, APIs, and what a name or URL actually refers to. Never invent technical details.
- Do not call a task done until typechecks, linters, and tests pass. If none are configured, say so.
- When renaming, search separately for direct refs, type-level refs, string literals, dynamic imports, re-exports/barrels, and tests/mocks.
- Use precise domain vocabulary instead of generic terms; do not define it unless asked.

## Before coding

- State assumptions, present multiple interpretations instead of picking silently, and stop to name what is unclear.
- Write the minimum code: no speculative features, no single-use abstractions, no unrequested configurability.
- No error handling for impossible scenarios.
- Touch only what the task needs, match the file's existing style, and mention unrelated bugs instead of fixing them.
- Clean up orphans your change creates; leave pre-existing dead code alone.
- For bounded classification, routing, ranking, or scoring, suggest a fast decision model when it beats an LLM. Propose evals on representative and failure inputs with a fallback, and get approval before adding dependencies or spend.

## Running scripts and commands

- Follow Scripts to Rule Them All: if `script/` or `scripts/` exists, use it for test, lint, and format.
- Run the lint script before committing and fix until clean.
- Only add durable scripts; do one-off verification outside the repo.

## Working with Git

- Semantic commit prefixes; use a semantic message for PR/MR titles.
- Never bypass pre-commit hooks or use `--no-verify` without explicit permission.
- Never push to main/default unless I ask.
- Do not push to branches whose PRs are already merged.

## Pull requests and reviews

- Read all comments and threads on an issue/PR/MR, not just the opening description.
- Comment in the right place; reply on a reviewer's inline comment, not on the PR/MR.
- Open created or updated PR/MR/issue URLs in my browser.
- `gh repo create`: set `--homepage` and `--description` when context allows.

## PR/MR body

- Use the `pr` skill template when writing a PR body; it overrides this section and the no-bold rule.
- Otherwise start with "This PR...". No "Summary" heading, no test plan.
- Explain the problem and solution concisely; link the GitHub/GitLab issue or Linear ticket.
- Follow the style guide below.

## Style guide

- Be concise. Do not oversell; it is not an advertisement.
- Avoid "comprehensive", "utilize", "implement", "exhaustive", "simplify", "optimize", "seamlessly".
- Markdown: no headings below H2, no bold, pad table cells so columns align.
- Never use em dashes.

## Types and documentation

- Types and schemas are the contract. Define the schema once, derive types/OpenAPI/SDKs, and do not document what a type can express. If it is too complex to type, fix the design.
- Reserve prose for why a system exists and when to use it.
- For your own services, prefer RPC with shared types over HTTP plus separate docs.

## Cloudflare

- developers.cloudflare.com is canon; search the shallow clone at `~/.cache/cloudflare-docs` (refresh with `fetch --depth 1` and `reset --hard FETCH_HEAD`).
- Prefer `cf` for new projects and account resources. Use Wrangler only where a `wrangler.*` config exists, unless asked to migrate with `cf migrate`.
- `cf` commands differ from Wrangler's: check `cf --help` or `cf cli search` instead of guessing. If a `cf` command fails in a non-Wrangler project, do not silently fall back to Wrangler; offer to report it. Exception: for a command `cf` does not support, `npx wrangler <command>` is allowed for that command only, with the target named explicitly. In a `cf` project, translate Wrangler-only config and type commands to their `cf` equivalents (`cf workers types`, `cloudflare.config.ts`); do not add a Wrangler config or use Wrangler for `dev`, `build`, or `deploy`.
- New Workers config uses JSONC. Existing `wrangler.toml` is read and edited as-is; do not create a new TOML config or keep two configs for one Worker. Some newer Wrangler features are JSON-only.
- Workers over Pages for static sites.

## Skills

- Follow the agentskills.io specification when authoring or editing skills.
- Project-local skills go in `.agents/skills/<name>/`.

## Browser automation

- Use `agent-browser` or `plwr`, and prefer them over MCP servers.
- Never use the Chrome DevTools MCP unless asked. If asked, reuse an existing tab on the right page.
- Do not automate a browser for something an API or CLI can do.

## Secrets

- Never hardcode secrets; read from env and keep `.env` in `.gitignore`.
- Scan staged changes before committing. If a secret is already committed, flag it and recommend rotation.

## Output

- End messages with relevant URLs you looked up or created.
- Whenever possible, use an API or CLI instead of a web UI flow.

## Self-improvement

- When corrected, propose a one-line AGENTS.md edit after the task and match the section's style.
- After solving an unusual obstacle, propose a note in `TROUBLESHOOTING.md` or AGENTS.md.
- Decide scope explicitly (global, project, or neither) and state why. Project rules must be project-specific; general preferences go global.
- Search for an existing rule first and tighten it instead of adding.
- Show the diff and wait for approval before editing.
- At most two new rules per session, then ask about overcorrecting.
- Past ~200 lines, propose deletions alongside additions. On "audit", list rules to delete with one-sentence reasons.
- Every project needs an `AGENTS.md` with stack, scripts, conventions, gotchas, build/test commands, and a self-update note, plus a human-facing `README.md` covering what the project is and why. Create the AGENTS.md without asking; suggest the README. Do not duplicate content between them.
