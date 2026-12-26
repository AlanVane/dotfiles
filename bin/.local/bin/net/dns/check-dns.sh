#!/usr/bin/env bash
set -u

echo "===== 1. resolved 状态 ====="
resolvectl status

echo
echo "===== 2. 各链路 DNS（期望只有 Global: 127.0.0.1:1053，wlo1 和 usq* 都为空）====="
resolvectl dns

echo
echo "===== 3. resolv.conf ====="
readlink -f /etc/resolv.conf
grep -vE '^\s*(#|$)' /etc/resolv.conf

echo
echo "===== 4. 53 端口监听 ====="
ss -lntup 2>/dev/null | grep -E ':(53|1053)\b' || true

echo
echo "===== 5. 自动检查是否还有 per-link DNS 泄漏 ====="
bad=$(resolvectl dns | awk -F': ' 'NR>1 && NF>1 && $2!="" {print}')
if [ -n "$bad" ]; then
  echo "FAIL: 仍有链路 DNS:"
  echo "$bad"
else
  echo "OK: 没有 per-link DNS"
fi

echo
echo "===== 6. 多次解析测试（每次都应是 rc=0）====="
for i in 1 2 3 4 5; do
  printf 'opencode.ai try %d: ' "$i"
  out=$(timeout 5 dig opencode.ai A +short +time=2 +tries=1 2>&1)
  rc=$?
  echo "[rc=$rc] $(echo "$out" | tr '\n' ' ')"
done

for d in archlinux.org example.com github.com www.baidu.com; do
  printf '%-18s ' "$d"
  out=$(timeout 6 dig "$d" A +short +time=3 +tries=1 2>&1)
  rc=$?
  echo "[rc=$rc] $(echo "$out" | tr '\n' ' ' | cut -c1-100)"
done

echo
echo "===== 7. 链路对比 ====="
echo "-- paopaodns 127.0.0.1:1053:"
dig @127.0.0.1 -p1053 opencode.ai A +short
echo "-- resolved stub 127.0.0.53:"
dig @127.0.0.53 opencode.ai A +short
echo "-- resolvectl query:"
resolvectl query opencode.ai | head -8
echo "-- getent:"
getent ahosts opencode.ai | head -3
echo "-- 预期失败的 127.0.0.1:53（不是故障）:"
dig @127.0.0.1 -p53 opencode.ai A +short +time=2 +tries=1 2>&1 | tail -2
