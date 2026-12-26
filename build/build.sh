#!/usr/bin/env bash
# Build the firmware from source (needs Docker; the first run downloads an ESP-IDF image of about 5 GB)
#   Base  : ESP-IDF v5.5.7, which already has the fix for the TX stall (esp-idf 851af557)
#   patch/: fix for false USB disconnects (esp-idf 3c68628dc); two files from release/v5.5 at 4a3d9c600b7e
#   src/  : examples/openthread/ot_rcp plus 2048-byte USB buffers (like esp-idf fb093e586) and the XIAO onboard antenna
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
