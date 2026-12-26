#!/usr/bin/env bash
# ファームをソースから作り直す（Dockerが必要。初回は約5GBのESP-IDFイメージを取得する）
#   土台  : ESP-IDF v5.5.7（送信失敗で止まる不具合の修正 esp-idf 851af557 を収録済み）
#   patch/: USB切断の誤判定をなくす修正 esp-idf 3c68628dc。release/v5.5 の 4a3d9c600b7e から取り出した2ファイル
#   src/  : examples/openthread/ot_rcp を元に、USBバッファ2048(fb093e586と同じ考え方)とXIAOの内蔵アンテナ選択を追加
set -euo pipefail
cd "$(dirname "$0")"; mkdir -p out
IMAGE=espressif/idf:v5.5.7@sha256:0c586ef0d297a8f38ff30a7e43916173599c185733d1300c32fe4ed3d2078e6b
docker run --rm --network none --cap-drop ALL -e HOME=/tmp -e IDF_COMPONENT_MANAGER=0 -u "$(id -u):$(id -g)" \
  -v "$PWD/src:/project:ro" -v "$PWD/out:/out" \
  -v "$PWD/patch/usb_serial_jtag_connection_monitor.c:/opt/esp/idf/components/esp_driver_usb_serial_jtag/src/usb_serial_jtag_connection_monitor.c:ro" \
  -v "$PWD/patch/usb_serial_jtag_ll.h:/opt/esp/idf/components/hal/esp32c6/include/hal/usb_serial_jtag_ll.h:ro" \
  "$IMAGE" bash -c '
  cp -r /project /tmp/p && cd /tmp/p && export IDF_TARGET=esp32c6 &&
  idf.py -B /tmp/build -D SDKCONFIG=/tmp/sdkconfig build &&
  cd /tmp/build && esptool.py --chip esp32c6 merge_bin -o /out/xiao-esp32c6-ot-rcp.bin @flash_args && cp /tmp/sdkconfig /out/'
sha256sum out/xiao-esp32c6-ot-rcp.bin
