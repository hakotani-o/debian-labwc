#!/bin/bash

#suite=plucky
suite=forky
#Uri="http://ftp.udx.icscoe.jp/Linux/debian/"
Uri="http://ftp.us.debian.org/debian/"
#Uri="https://mirror.hashy0917.net/debian/"


sudo apt-get install debian-archive-keyring


	start_time=`date`

	sudo rm -f log?
	sudo ./build_kernel_env.sh orangepi-5-rk3588s_defconfig $Uri $suite kernel
#	sudo ./build_kernel_env.sh orangepi-5-rk3588s_defconfig $Uri $suite u-boot
	sudo ./mesa-build-env.sh arm64 upstream $Uri $suite
	echo "########################## ROOTFS START ############################"
	sudo ./build_deb_pkg.sh arm64 $Uri $suite
	#sudo ./ELEC_debian_ffmpeg_env.sh arm64 $Uri $suite
	sudo ./rootfs-bootstrap.sh arm64 $Uri $suite
	echo "########################## ROOTFS END ############################"
	sudo ./disk_image.sh arm64 orangepi-5 rk3588s-orangepi-5
	sudo mv overlay/u-boot-rockchip.bin overlay/orangepi-5-u-boot-rockchip.bin
	sudo ./build_kernel_env.sh orangepi-5-plus-rk3588_defconfig $Uri $suite u-boot
	sudo ./disk_image.sh arm64 orangepi-5-plus rk3588-orangepi-5-plus
	sudo mv overlay/u-boot-rockchip.bin overlay/orangepi-5-PLUS-u-boot-rockchip.bin

	echo "$start_time"
	date
