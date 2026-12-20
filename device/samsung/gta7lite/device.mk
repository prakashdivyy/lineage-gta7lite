# SPDX-License-Identifier: Apache-2.0
# Device configuration for Samsung Galaxy Tab A7 Lite LTE (SM-T225 / gta7lite)

LOCAL_PATH := device/samsung/gta7lite

# Device characteristics (tablet — enables proper tablet UI & dual stereo audio policy)
PRODUCT_CHARACTERISTICS := tablet
PRODUCT_AAPT_CONFIG := normal large tvdpi hdpi
PRODUCT_AAPT_PREF_CONFIG := tvdpi

# Shipping API level, VNDK v31 (for stock vendor), & Dynamic Partitions
PRODUCT_SHIPPING_API_LEVEL := 30
PRODUCT_EXTRA_VNDK_VERSIONS := 31
PRODUCT_USE_DYNAMIC_PARTITIONS := true

# Overlays (backlight scale, rounded corners, VoLTE / SMS-over-IMS)
DEVICE_PACKAGE_OVERLAYS += \
    $(LOCAL_PATH)/overlay

# Init scripts (Samsung imsd native daemon), privapp-permissions, & prebuilt DTB
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/configs/init/imsd.rc:$(TARGET_COPY_OUT_SYSTEM)/etc/init/imsd.rc \
    $(LOCAL_PATH)/configs/init/multiclientd.rc:$(TARGET_COPY_OUT_SYSTEM)/etc/init/multiclientd.rc \
    $(LOCAL_PATH)/configs/permissions/privapp-permissions-com.sec.imsservice.xml:$(TARGET_COPY_OUT_SYSTEM)/etc/permissions/privapp-permissions-com.sec.imsservice.xml \
    $(LOCAL_PATH)-kernel/dtb:dtb.img

# Audio (use stock vendor stereo audio policy — do not override with phone mono routing)
PRODUCT_PACKAGES += \
    android.hardware.audio@6.0-impl \
    android.hardware.audio.effect@6.0-impl \
    audio.bluetooth.default \
    audio.r_submix.default \
    audio.usb.default

# Samsung IMS & Telephony Stack (Path A — prebuilt stock imsservice + imsd + shims)
PRODUCT_PACKAGES += \
    imsservice \
    imsd \
    multiclientd

# Inherit proprietary vendor blobs (populated via extract-files.sh)
$(call inherit-product-if-exists, vendor/samsung/gta7lite/gta7lite-vendor.mk)
