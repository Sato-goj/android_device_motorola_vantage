#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

DEVICE_PATH := device/motorola/vantage

# Inherit from motorola sm8845-common
include device/motorola/sm8845-common/BoardConfigCommon.mk

# Bootloader
TARGET_BOOTLOADER_BOARD_NAME := vantage

# Display
TARGET_SCREEN_DENSITY := 480

# Kernel
TARGET_KERNEL_BAZEL_FLAGS += --//vendor/motorola/sm8845:moto_product=vantage

# DTB / DTBO

# The canoe_perf kernel build carries the avr and vantage device trees both, so
# limit the images this device packs to vantage's own: sm8845-common's *base
# wildcard would also merge alor-avr-base.dtb into the boot image, and the
# default * dtbo wildcard would add avr's overlay to the dtbo image.
TARGET_MERGE_DTBS_WILDCARD := *vantage*base
TARGET_MERGE_DTBOS_WILDCARD := alor-vantage*

# Partitions
ifneq ($(WITH_GMS),true)
BOARD_PRODUCTIMAGE_PARTITION_RESERVED_SIZE := 3318226944
BOARD_SYSTEMIMAGE_PARTITION_RESERVED_SIZE := 873680896
BOARD_SYSTEM_EXTIMAGE_PARTITION_RESERVED_SIZE := 916299776
endif
BOARD_MOT_DP_GROUP_SIZE := 31134318592 # ( BOARD_SUPER_PARTITION_SIZE - 4MB )
BOARD_SUPER_PARTITION_SIZE := 31138512896

# Properties
TARGET_PRODUCT_PROP += $(DEVICE_PATH)/product.prop
TARGET_SYSTEM_EXT_PROP += $(DEVICE_PATH)/system_ext.prop
TARGET_VENDOR_PROP += $(DEVICE_PATH)/vendor.prop

# Recovery
TARGET_RECOVERY_UI_MARGIN_HEIGHT := 90

# Security
BOOT_SECURITY_PATCH := 2026-10-01
VENDOR_SECURITY_PATCH := $(BOOT_SECURITY_PATCH)

# SEPolicy
BOARD_VENDOR_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/vendor

# Verified Boot
BOARD_AVB_ROLLBACK_INDEX := 37
BOARD_AVB_VBMETA_SYSTEM_ROLLBACK_INDEX := $(BOARD_AVB_ROLLBACK_INDEX)

# VINTF
DEVICE_MANIFEST_FILE += $(DEVICE_PATH)/vintf/manifest.xml

# inherit from the proprietary version
include vendor/motorola/vantage/BoardConfigVendor.mk
