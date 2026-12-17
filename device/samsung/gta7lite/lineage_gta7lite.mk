# SPDX-License-Identifier: Apache-2.0

# Inherit common LineageOS configuration (full telephony/SMS/dialer + tablet characteristics in device.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)
$(call inherit-product, vendor/lineage/config/common_full_phone.mk)

# Inherit device configuration
$(call inherit-product, device/samsung/gta7lite/device.mk)

PRODUCT_NAME := lineage_gta7lite
PRODUCT_DEVICE := gta7lite
PRODUCT_MANUFACTURER := samsung
PRODUCT_BRAND := samsung
PRODUCT_MODEL := SM-T225

PRODUCT_GMS_CLIENTID_BASE := android-samsung-ss

PRODUCT_BUILD_PROP_OVERRIDES += \
    PRIVATE_BUILD_DESC="gta7liteeea-user 14 UP1A.231005.007 T225XXSBEYE4 release-keys"

BUILD_FINGERPRINT := samsung/gta7liteeea/gta7lite:14/UP1A.231005.007/T225XXSBEYE4:user/release-keys
