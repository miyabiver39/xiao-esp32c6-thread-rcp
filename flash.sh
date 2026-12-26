#!/usr/bin/env bash
# XIAO ESP32C6 に、固まりにくくしたThread RCPファームを書き込む（Linux / macOS）
# 使い方: ./flash.sh [ポート名]   ポート名を省くと自動で探す
set -euo pipefail
cd "$(dirname "$0")"
die() { echo "✗ $*" >&2; exit 1; }
BIN=firmware/xiao-esp32c6-ot-rcp.bin

command -v python3 >/dev/null || die "python3 がありません。先に入れてください"
if command -v sha256sum >/dev/null; then SUM="sha256sum"; else SUM="shasum -a 256"; fi
( cd firmware && $SUM -c SHA256SUMS >/dev/null 2>&1 ) || die "ファームのハッシュが一致しません。ダウンロードし直してください（何も書き込んでいません）"
echo "✓ ファームのハッシュを確認"

PORT="${1:-}"
if [ -z "$PORT" ]; then
  shopt -s nullglob
  # ESP32-C6内蔵のUSB Serial/JTAGだけを探す
  found=(/dev/serial/by-id/usb-Espressif_USB_JTAG_serial_debug_unit_* /dev/cu.usbmodem*)
  [ ${#found[@]} -gt 0 ] || die "XIAOが見つかりません。データ通信対応のケーブルか確かめ、だめならBOOTボタンを押したまま挿し直してください"
  [ ${#found[@]} -eq 1 ] || die "候補が複数あります。XIAO以外を外すか、ポート名を指定してください: ${found[*]}"
  PORT=${found[0]}
fi
[ -e "$PORT" ] || die "$PORT がありません"
if [ -L "$PORT" ]; then PORT=$(readlink -f "$PORT"); fi
echo "✓ 書き込み先: $PORT"

cat <<'MSG'

  ・対象は Seeed Studio XIAO ESP32C6 だけです。ほかの基板には使わないでください
  ・XIAOの中身はすべて消え、Thread RCPファームに置き換わります
  ・OTBRなど、XIAOを使っているプログラムは先に止めてください

MSG
read -r -p "書き込むなら yes と入力: " a
[ "$a" = yes ] || die "中止しました（何も書き込んでいません）"

if [ ! -x .venv/bin/esptool ]; then
  echo "書き込みツール(esptool)を用意しています…"
  python3 -m venv .venv || die "venvを作れません。Debian/Ubuntuなら sudo apt install python3-venv を実行してください"
  .venv/bin/pip install -q 'esptool>=5,<6' || die "esptoolを入れられません。ネット接続を確かめてください"
fi

SUDO=""; [ -w "$PORT" ] || SUDO=sudo
$SUDO .venv/bin/esptool --chip esp32c6 --port "$PORT" --baud 460800 --after hard-reset \
  write-flash --erase-all 0x0 "$BIN" || die "書き込みに失敗しました。USBを抜き、BOOTボタンを押したまま挿し直して、もう一度実行してください"
echo; echo "✓ 書き込み完了。止めていたOTBRを起動してください（動かないときはUSBを挿し直す）"
