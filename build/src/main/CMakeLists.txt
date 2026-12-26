idf_component_register(SRCS "esp_ot_rcp.c"
                       INCLUDE_DIRS "."
                       PRIV_REQUIRES esp_event nvs_flash openthread vfs esp_driver_gpio esp_driver_uart esp_driver_spi esp_driver_usb_serial_jtag)
