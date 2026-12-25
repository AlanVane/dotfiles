#!/bin/sh
exec env \
  LD_PRELOAD=/usr/lib/libstdc++.so.6:/usr/lib/libgcc_s.so.1:/usr/lib/libwayland-client.so.0 \
  "$HOME/bin/AppImage/usque-v0.4.0-linux-amd64.AppImage" "$@"
