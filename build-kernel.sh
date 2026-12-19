#!/bin/bash

set -eE
trap 'echo Error: in $0 on line $LINENO' ERR

set -x

linux_dir=$1
rm -rf $linux_dir && mkdir $linux_dir
cd $linux_dir

#git clone --depth 1 https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git -b linux-7.3.y
git clone --depth 1 https://github.com/torvalds/linux.git -b v7.4-rc7

cd linux

patch -p1 -i /aa.txt || true
patch -p1 -i /bb.txt || true
patch -p1 -i /cc.txt || true

# 2026-12-19 hym8563 PATCH for rk3588-orangepi-5-plus.dts
patch -p1 -i /hym8563.patch

cp /my-add.txt .
wget https://raw.githubusercontent.com/archlinuxarm/PKGBUILDs/refs/heads/master/core/linux-aarch64/config

sed -i '/_AC97_/d' config
sed -i '/CONFIG_WLAN_VENDOR_SILABS/d' config
sed -i '/^CONFIG_INFINIBAND/d' config
sed -i '/^CONFIG_SND_SOC_FSL_/d' config
sed -i '/^CONFIG_SND_HDA/d' config
sed -i '/^CONFIG_SND_SOC_IMX_AUDMUX/d' config
sed -i '/^CONFIG_DRM_LONTIUM_LT8912B/d' config
sed -i '/^CONFIG_DRM_LONTIUM_LT9611/d' config
sed -i '/^CONFIG_DRM_LONTIUM_LT9611UXC/d' config
sed -i '/^CONFIG_DRM_TOSHIBA_TC358767/d' config
sed -i '/^CONFIG_DRM_TI_TFP410/d' config
# dont delete CONFIG_DRM_TI_SN65DSI86
#sed -i '/^CONFIG_DRM_TI_SN65DSI86/d' config
sed -i '/^CONFIG_DRM_I2C_ADV7511/d' config
sed -i '/^CONFIG_DRM_BOCHS/d' config
sed -i '/^CONFIG_DRM_CIRRUS_QEMU/d' config
sed -i '/^CONFIG_DRM_LIMA/d' config

sed -i '/^CONFIG_BROADCOM_PHY/d' config
sed -i '/^CONFIG_BCM54140_PHY/d' config
sed -i '/^CONFIG_BCM7XXX_PHY/d' config
sed -i '/^CONFIG_BCM87XX_PHY/d' config
sed -i '/^CONFIG_MICROCHIP_PHY/d' config


#make defconfig
./scripts/kconfig/merge_config.sh -m config ./my-add.txt

./scripts/config --set-val DEBUG_INFO_NONE y
./scripts/config --disable DEBUG_INFO_DWARF_TOOLCHAIN_DEFAULT
./scripts/config --disable DEBUG_INFO_DWARF4
./scripts/config --disable DEBUG_INFO_DWARF5

make olddefconfig
sed -i 's/CONFIG_LOCALVERSION="-ARCH"/CONFIG_LOCALVERSION=""/' .config
cp .config /2-config.txt

export KCFLAGS=" -O2 -mcpu=cortex-a76.cortex-a55+crypto+dotprod+nosve -fno-plt "
fakeroot make -j$(nproc) LOCALVERSION="-rockchip"  deb-pkg
cd ..
cp *.deb /


# Exit trap is no longer needed
trap '' EXIT

exit 0
