# Troubleshooting

Loaded on demand. Referenced from AGENTS.md.

## Cloudflare: 7403 / 10000 despite a valid session

If a remote `cf` or `wrangler` command fails with `code: 7403` ("account is not valid or is not authorized") or `code: 10000` ("Authentication error") while `cf auth whoami` / `wrangler whoami` shows the right account, a stray `CLOUDFLARE_API_KEY` / `CLOUDFLARE_ACCOUNT_ID` / `CLOUDFLARE_API_TOKEN` env var is overriding the OAuth session. The account ID in the failing API URL will not match `whoami`. Re-run with:

```
env -u CLOUDFLARE_API_KEY -u CLOUDFLARE_ACCOUNT_ID -u CLOUDFLARE_SUPERTOKEN -u CLOUDFLARE_API_TOKEN cf ...
```

or the same wrapper around `npx wrangler ...`.

## GitHub MCP from a Worker

Use `https://api.githubcopilot.com/mcp/` with a PAT in an `Authorization: Bearer` header. The `mcp.github.com` hostname triggers Cloudflare error 1016 from Worker context. OAuth is unavailable from non-browser Workers.

## Chrome CDP connection fails

- Chrome allows one client on its browser-level debugging WebSocket. A 403 means stop the other client first.
- `/json` HTTP discovery is disabled on the default profile; read `DevToolsActivePort` instead.
- Node's built-in `WebSocket` sends an `Origin` header that Chrome rejects.
- If Chrome is waiting for me to approve remote debugging and I have not responded in about 30 seconds, alert me audibly with `afplay /System/Library/Sounds/Glass.aiff; say "Hey, I need DevTools access over here"`, then keep waiting or retry. Repeat at most every couple of minutes.

## launchd (macOS)

launchd agents do not inherit shell env vars from the profile. Set anything scheduled jobs depend on in the plist's `EnvironmentVariables`.
