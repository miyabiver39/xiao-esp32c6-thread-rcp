#!/usr/bin/env bash
# Flash the Thread RCP firmware to a Seeed Studio XIAO ESP32C6 (Linux / macOS)
# Usage: bash flash.sh [port]      The port is detected automatically if omitted.
# Messages are in Japanese on a Japanese system and in English otherwise.
# To choose: RCP_LANG=en bash flash.sh  /  RCP_LANG=ja bash flash.sh
set -euo pipefail
cd "$(dirname "$0")"
case "${RCP_LANG:-${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}}" in ja*) JA=1;; *) JA=0;; esac
t() { if [ "$JA" = 1 ]; then printf '%s\n' "$2"; else printf '%s\n' "$1"; fi; }   # t "English" "日本語"
die() { echo "✗ $(t "$1" "$2")" >&2; exit 1; }
BIN=firmware/xiao-esp32c6-ot-rcp.bin

command -v python3 >/dev/null || die "python3 was not found. Install it first." "python3 がありません。先に入れてください"
if command -v sha256sum >/dev/null; then SUM="sha256sum"; else SUM="shasum -a 256"; fi
( cd firmware && $SUM -c SHA256SUMS >/dev/null 2>&1 ) || die \
  "The firmware hash does not match. Download the kit again. (Nothing was written.)" \
  "ファームのハッシュが一致しません。ダウンロードし直してください（何も書き込んでいません）"
echo "✓ $(t "Firmware hash verified" "ファームのハッシュを確認")"

PORT="${1:-}"
if [ -z "$PORT" ]; then
  shopt -s nullglob
  # Look only for the built-in USB Serial/JTAG port
  found=(/dev/serial/by-id/usb-Espressif_USB_JTAG_serial_debug_unit_* /dev/cu.usbmodem*)
  [ ${#found[@]} -gt 0 ] || die \
    "No XIAO was found. Check that the USB cable carries data. If it still fails, hold the BOOT button while plugging the board in." \
    "XIAOが見つかりません。データ通信対応のケーブルか確かめ、だめならBOOTボタンを押したまま挿し直してください"
  [ ${#found[@]} -eq 1 ] || die \
    "More than one candidate was found. Unplug the other boards or pass the port: ${found[*]}" \
    "候補が複数あります。XIAO以外を外すか、ポート名を指定してください: ${found[*]}"
  PORT=${found[0]}
fi
[ -e "$PORT" ] || die "$PORT does not exist." "$PORT がありません"
if [ -L "$PORT" ]; then PORT=$(readlink -f "$PORT"); fi
echo "✓ $(t "Port" "書き込み先"): $PORT"

echo
t "  - For the Seeed Studio XIAO ESP32C6 only. Do not use it on other boards." \
  "  ・対象は Seeed Studio XIAO ESP32C6 だけです。ほかの基板には使わないでください"
t "  - Everything on the XIAO will be erased and replaced with the Thread RCP firmware." \
  "  ・XIAOの中身はすべて消え、Thread RCPファームに置き換わります"
t "  - Stop OTBR and any other program that uses the XIAO first." \
  "  ・OTBRなど、XIAOを使っているプログラムは先に止めてください"
echo
read -r -p "$(t "Type yes to flash: " "書き込むなら yes と入力: ")" a || a=""
[ "$a" = yes ] || die "Cancelled. (Nothing was written.)" "中止しました（何も書き込んでいません）"

if [ ! -x .venv/bin/esptool ]; then
  t "Preparing the flashing tool (esptool)..." "書き込みツール(esptool)を用意しています…"
  python3 -m venv .venv || die \
    "Could not create a venv. On Debian/Ubuntu, run: sudo apt install python3-venv" \
    "venvを作れません。Debian/Ubuntuなら sudo apt install python3-venv を実行してください"
  .venv/bin/pip install -q 'esptool>=5,<6' || die \
    "Could not install esptool. Check your internet connection." \
    "esptoolを入れられません。ネット接続を確かめてください"
fi

SUDO=""; [ -w "$PORT" ] || SUDO=sudo
$SUDO .venv/bin/esptool --chip esp32c6 --port "$PORT" --baud 460800 --after hard-reset \
  write-flash --erase-all 0x0 "$BIN" || die \
  "Flashing failed. Unplug the board, hold the BOOT button while plugging it back in, and run this again." \
  "書き込みに失敗しました。USBを抜き、BOOTボタンを押したまま挿し直して、もう一度実行してください"
echo
echo "✓ $(t "Flashing complete. Start OTBR again. (If it does not work, replug the board.)" \
  "書き込み完了。止めていたOTBRを起動してください（動かないときはUSBを挿し直す）")"
