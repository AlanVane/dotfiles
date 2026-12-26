#!/usr/bin/env bash
set -euo pipefail

# 1. 恢复 NetworkManager 配置：不写 resolv.conf，也不向 resolved 推送链路 DNS
sudo tee /etc/NetworkManager/conf.d/dns.conf >/dev/null <<'EOF'
[main]
dns=none
systemd-resolved=false
EOF

# 2. 让 NetworkManager 重新读取配置
sudo systemctl reload NetworkManager

# 3. 清理 resolved 已缓存的 per-link DNS 状态（重读文件不会自动清掉）
sudo resolvectl revert wlo1 || true

# 4. 清理当前 v2rayA TUN 接口上残留的 DNS 配置（如果 TUN 仍存在）
for l in $(ip -o link show | awk -F': ' '$2 ~ /^usq/ {print $2}'); do
  echo "revert TUN link: $l"
  sudo resolvectl revert "$l" || true
done

# 5. 可选：确认没有其他接口需要 dhcpcd 后，停用它，避免和 NetworkManager 抢 wlo1
# sudo systemctl disable --now dhcpcd.service

echo "done. 接下来重启 v2rayA 容器或重新切换一次透明代理，让 TUN 重建。"
