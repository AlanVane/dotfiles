# systemd-resolved 作为 paopaodns 前端的 DNS 配置

记录日期：2026-12-26
适用主机：Arch Linux，主机名 `cyberhacklab`

## 结论与拓扑

本机 paopaodns 运行在 Docker 中，监听 `127.0.0.1:1053`。systemd-resolved 作为本机统一 DNS 前端，最终链路如下：

```text
应用
  ├─ glibc nss-resolve ──> systemd-resolved ──> paopaodns 127.0.0.1:1053
  └─ 读 /etc/resolv.conf ──> 127.0.0.53:53 (systemd-resolved stub)
                                                   └──> paopaodns 127.0.0.1:1053
```

原则：systemd-resolved 只把 paopaodns 作为上游，不接受 NetworkManager 或 v2rayA TUN 注入的其他 DNS。

`FallbackDNS=` 为空表示 paopaodns 停止时本机解析会失败，不会自动绕过到其他 DNS。这是预期行为。

## 最终配置清单

## `/etc/systemd/resolved.conf.d/paopao.conf`

```ini
[Resolve]
DNS=127.0.0.1:1053
FallbackDNS=
DNSStubListener=yes
MulticastDNS=no
LLMNR=no
```

## `/etc/NetworkManager/conf.d/dns.conf`

```ini
[main]
dns=none
systemd-resolved=false
```

- `dns=none`：NetworkManager 不写 `/etc/resolv.conf`。
- `systemd-resolved=false`：NetworkManager 不把 DHCP 获取的链路 DNS 推送给 systemd-resolved。
- 这一行不要注释掉，否则 wlo1 的 `192.168.3.1` 会被重新注入 resolved。

## `/etc/resolv.conf`

必须是软链接，不要手工编辑：

```text
/etc/resolv.conf -> /run/systemd/resolve/stub-resolv.conf
```

生成内容应包含：

```text
nameserver 127.0.0.53
options edns0 trust-ad
search .
```

## `/etc/nsswitch.conf`

保留 `hosts:` 行中的 `resolve`：

```text
hosts: mymachines resolve [!UNAVAIL=return] files myhostname dns
```

## v2rayA 设置

在 v2rayA Web 管理界面（http://127.0.0.1:2017）进入 设置 → DNS 设置：

- 选择“仅服务”或“关闭”。
- 不要选择“服务与接管”，该模式会改写系统解析器并向 systemd-resolved 注入 TUN DNS。

改完后需要重启 v2rayA 容器或重新切换一次透明代理，让 TUN 重建。先运行 `docker ps` 确认 v2rayA 容器名，当前名称为 `v2raya-v2517`：

```bash
docker restart v2raya-v2517
```

## systemd 服务状态

```text
systemd-resolved.service            enabled, active
systemd-resolved-varlink.socket     active
systemd-resolved-monitor.socket     active
```

## 关键机制与常见坑

- systemd-resolved 的 stub 只监听 `127.0.0.53:53` 和 `127.0.0.54:53`，不会监听 `127.0.0.1:53`。
  - `dig 域名 @127.0.0.1 -p53` 报 `connection refused` 是正常现象。
  - 测试应使用默认 `dig 域名`（读取 `/etc/resolv.conf`）、`dig @127.0.0.53 域名` 或 `resolvectl query 域名`。
  - `127.0.0.54:53` 是代理模式入口，功能比 `.53` 少，日常测试用 `.53`。
- NetworkManager 的 `dns=none` 只控制 `/etc/resolv.conf`，不等于不向 resolved 推送 DNS。必须同时设置 `systemd-resolved=false`。
  - 被推送时的 resolved 日志特征：`wlo1: Bus client set DNS server list to: 192.168.3.1`。
- 只改 `systemd-resolved=false` 不会清除已经存在的 per-link DNS。
  - systemd-resolved 会把链路配置持久化在 `/run/systemd/resolve/netif/`，重启服务后可能恢复旧配置。
  - 必须执行 `resolvectl revert wlo1`，以及 `resolvectl revert <TUN接口>` 清理残留。
- v2rayA TUN 处于“服务与接管”模式时会注入 `198.18.0.1`、`fd00::1` 和路由域 `~.`，并标记 `Default Route: yes`。
  - 它可能优先于 paopaodns，或与 paopaodns 竞争查询。
  - 日志会出现 UDP/TCP 反复降级的记录，表现为个别域名间歇性解析超时。
  - 判断方法：`resolvectl status`、`resolvectl dns`，以及 `resolvectl query 域名` 输出中的 `-- link: usq...`。
- 全局 DNS 和链路 DNS 同时存在时，查询可能走错上游或并行竞争。判断实际生效配置要看 `resolvectl status` / `resolvectl dns`，不能只看 `/etc/resolv.conf`。
- 关闭 mDNS 和 LLMNR 是为了避免与占用 5353 端口的程序（如 Chrome）冲突。
- 当前保持 `DNSSEC=no`、`DNSOverTLS=no`，由 paopaodns 负责上游加密与过滤。除非确认 paopaodns 不会改写或拦截需要校验的响应，否则不要打开。
- `resolvectl revert wlo1` 会改变运行状态，可能让原本被 `192.168.3.1` 掩盖的 TUN DNS 问题暴露出来，执行前先确认 DNS 来源。

## 脚本用法

脚本位置：

```text
bin/.local/bin/net/dns/fix-dns.sh
bin/.local/bin/net/dns/check-dns.sh
```

`fix-dns.sh` 会修改系统运行配置，不是只读测试脚本：

- 写入 `/etc/NetworkManager/conf.d/dns.conf`。
- reload NetworkManager。
- 执行 `resolvectl revert wlo1`。
- 对当前存在的 `usq*` TUN 接口执行 `resolvectl revert`。
- 脚本末尾注释掉的 dhcpcd 清理命令为可选项，见下文。

`check-dns.sh` 是只读检查脚本：

- 输出 resolved 状态和各链路 DNS。
- 检查是否还有 per-link DNS 泄漏。
- 连续多次执行 `dig`，并对比 paopaodns、resolved stub、resolvectl 和 getent 的结果。
- 保留 `dig @127.0.0.1 -p53` 的预期失败检查，用于确认 stub 端口行为。

标准操作顺序：

```bash
# 1. 先在 v2rayA 界面把 DNS 模式改为“仅服务”或“关闭”

# 2. 应用 DNS 修复
./bin/.local/bin/net/dns/fix-dns.sh

# 3. 重启 v2rayA 容器或重新切换一次透明代理，让 TUN 重建
docker ps
docker restart v2raya-v2517

# 4. 只读验证
./bin/.local/bin/net/dns/check-dns.sh
```

如果 v2rayA 容器名变化，以 `docker ps` 的输出为准。重启 TUN 后如果 `resolvectl dns` 里仍出现 `usq*` 链路 DNS，说明 v2rayA 的 DNS 模式还不是“仅服务”或“关闭”，需要重新检查 v2rayA 设置。

## 验证基线

`resolvectl status` 期望结果：

```text
Global
         Protocols: -LLMNR -mDNS -DNSOverTLS DNSSEC=no/unsupported
  resolv.conf mode: stub
Current DNS Server: 127.0.0.1:1053
       DNS Servers: 127.0.0.1:1053
```

wlo1 和 `usq*` 链路不应再显示 `Current DNS Server`、`DNS Servers`、`Default Route: yes`。

`resolvectl dns` 期望只有：

```text
Global: 127.0.0.1:1053
```

链路项为空：

```text
Link 3 (wlo1):
Link ... (usq...):
```

端口监听期望：

```bash
ss -lntup | grep -E ':(53|1053)\b'
```

应看到 systemd-resolved 监听 `127.0.0.53:53` 和 `127.0.0.54:53`，paopaodns 入口监听 `1053`。

解析测试：

```bash
dig opencode.ai A +short
dig @127.0.0.53 opencode.ai A +short
dig @127.0.0.1 -p1053 opencode.ai A +short
resolvectl query opencode.ai
getent ahosts opencode.ai
```

连续多次 `dig opencode.ai A +short +time=2 +tries=1` 应全部返回结果且无超时。

已知观察：paopaodns 对 `archlinux.org` 曾出现首次查询约 1801ms、TTL 为 0，而路由器 DNS 和 v2rayA TUN DNS 约 200 到 330ms。如果以后个别域名慢，先直接用以下命令排除 paopaodns 上游或缓存问题：

```bash
dig @127.0.0.1 -p1053 域名 A +stats
```

## 可选清理事项

`dhcpcd.service` 当前为 enabled 且 active，同时 NetworkManager 也在管理 wlo1。日志中两者都在 wlo1 上执行 DHCP 并修改默认路由，路由表出现重复默认路由（metric 3003 和 20600）。dhcpcd 配置了 `nohook resolv.conf`，没有向 resolved 推送 DNS，不是本次 DNS 冲突的直接来源，但两套 DHCP 客户端管理同一网卡容易造成路由和连接状态变化。

确认没有其他网卡依赖 dhcpcd 后，可以停用：

```bash
sudo systemctl disable --now dhcpcd.service
```

如果其他网卡还需要 dhcpcd，则在 `/etc/dhcpcd.conf` 中排除 wlo1：

```text
denyinterfaces wlo1
```

另外，如果确有程序硬编码查询 `127.0.0.1:53`，可以在 `/etc/systemd/resolved.conf.d/paopao.conf` 增加 `DNSStubListenerExtra=127.0.0.1`。当前没有这个需求，不建议默认添加。

## 这次事件复盘

- 初始目标：本机已有 paopaodns（Docker，`127.0.0.1:1053`），希望由 systemd-resolved 做前端，统一给 glibc 和读取 `/etc/resolv.conf` 的程序提供解析。
- 第一个误区：`dig opencode.ai @127.0.0.1 -p53` 失败被当成解析故障。实际 systemd-resolved stub 只监听 `127.0.0.53:53` 和 `127.0.0.54:53`，`127.0.0.1:53` 本来就没有服务。
- 第二个问题：NetworkManager 即使配置了 `dns=none`，仍会把 wlo1 的 DHCP DNS `192.168.3.1` 推送给 resolved。需要同时配置 `systemd-resolved=false`。
- 第三个坑：配置 `systemd-resolved=false` 后 wlo1 的 `192.168.3.1` 仍然存在。原因是 resolved 在 `/run/systemd/resolve/netif/` 里持久化了 per-link 状态，重启 resolved 不会清掉，需要执行 `resolvectl revert wlo1`。
- 第四个问题：v2rayA TUN 的“服务与接管”模式会向 resolved 注入 `198.18.0.1`、`fd00::1` 和 `~.` 路由域，抢占 paopaodns 的解析路径。日志里持续出现该 DNS 的 UDP/TCP 降级抖动，造成间歇性超时。必须在 v2rayA 中改为“仅服务”或“关闭”。
- 排查过程中执行过 `resolvectl revert wlo1`，清掉 wlo1 链路 DNS 后，TUN DNS 的竞态问题暴露出来，出现短暂解析失败。之后又因为 `dns.conf` 中的 `systemd-resolved=false` 被注释，NetworkManager 在 resolved 重启后重新注入了 `192.168.3.1`。
- 最终修复组合：v2rayA DNS 模式改为“仅服务”或“关闭”；NetworkManager 保留 `dns=none` 和 `systemd-resolved=false`；清理 wlo1 和 v2rayA TUN 的 per-link DNS；用脚本做连续解析验证。
- 后续注意事项：不要注释 `systemd-resolved=false`；v2rayA 更新、重连或切换透明代理后，检查 `resolvectl dns` 是否有链路 DNS 重新出现；网络异常时先看 `resolvectl status`、`resolvectl dns` 和 `journalctl -u systemd-resolved -b`。
