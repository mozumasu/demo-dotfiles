#!/bin/bash

# @raycast.schemaVersion 1
# @raycast.title Reload AeroSpace Config
# @raycast.mode compact
# @raycast.packageName AeroSpace
# @raycast.icon 🔄
# @raycast.description AeroSpace の設定ファイルを読み直す

# Raycast から実行したときの PATH に nix のプロファイルがなくても aerospace を見つけられるように足す
export PATH="/etc/profiles/per-user/$USER/bin:/run/current-system/sw/bin:$PATH"

if aerospace reload-config; then
  echo "AeroSpace の設定を読み直しました"
else
  echo "AeroSpace の設定を読み直せませんでした"
  exit 1
fi
