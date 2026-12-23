#!/bin/bash

set -eE
trap 'echo Error: in $0 on line $LINENO' ERR

if [ "$(id -u)" -ne 0 ]; then 
    echo "Please run as root"
    exit 1
fi
suite=$3
Uri=$2
#Uri="http://ports.ubuntu.com/ubuntu-ports
# ディスクイメージを作成するために必要なツールをインストール
sudo apt-get update && sudo apt-get -y install  debootstrap systemd-container 

#Bootstrap the system
rm -rf $1
mkdir $1
chroot_dir=$1
mem_size=`free --giga|grep Mem|awk '{print $2}'`
if [ $mem_size -gt 13 ]; then
	mount -t tmpfs -o size=12G tmpfs $chroot_dir
fi

	debootstrap $suite arm64 $Uri

export DEBIAN_FRONTEND=noninteractive
export DEBCONF_NONINTERACTIVE_SEEN=true
export  LC_ALL=C
export  LC_CTYPE=C
export  LANGUAGE=C
export  LANG=C 

#Setup DNS
echo "127.0.0.1 localhost" > $1/etc/hosts
echo "127.0.0.1 ubuntu-desktop" > $1/etc/hosts
echo "nameserver 8.8.8.8" > $1/etc/resolv.conf
echo "nameserver 8.8.4.4" >> $1/etc/resolv.conf

#sources.list setup
rm $1/etc/hostname
echo "debian-desktop" > $1/etc/hostname
{
echo "Types: deb"
echo "URIs: $Uri"
echo "Suites: $suite $suite-updates $suite-backports"
echo "Components: main contrib non-free non-free-firmware"
echo "Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg"
echo ""
echo "## Ubuntu security updates. Aside from URIs and Suites,"
echo "## this should mirror your choices in the previous section."
echo "Types: deb"
echo "URIs: http://security.debian.org"
echo "Suites: $suite-security"
echo "Components: main contrib non-free non-free-firmware"
echo "Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg"
} > $1/etc/apt/sources.list.d/debian.sources
rm -f $1/etc/apt/sources.list

echo "\n##################	systemd-nspawn	START	#######################\n"

systemd-nspawn -D $1 --resolv-conf=replace-host -E DEBIAN_FRONTEND=noninteractive --as-pid2 apt-get clean
systemd-nspawn -D $1 --resolv-conf=replace-host -E DEBIAN_FRONTEND=noninteractive --as-pid2 apt-get update
systemd-nspawn -D $1 --resolv-conf=replace-host -E DEBIAN_FRONTEND=noninteractive --as-pid2 apt-get -y upgrade
systemd-nspawn -D $1 --resolv-conf=replace-host -E DEBIAN_FRONTEND=noninteractive --as-pid2 apt-get -y dist-upgrade
systemd-nspawn -D $1 --resolv-conf=replace-host -E DEBIAN_FRONTEND=noninteractive --as-pid2 apt-get -y install build-essential \
flex libssl-dev bc rsync kmod cpio xz-utils fakeroot python3 bison \
python-is-python3 debhelper python3-pyelftools \
swig libfdt-dev libpython3-dev \
git fakeroot libssl-dev libelf-dev libgnutls28-dev sudo


#systemd-nspawn -D $1 --resolv-conf=replace-host -E DEBIAN_FRONTEND=noninteractive --as-pid2 apt-get -y install meson ninja-build pkgconf pkgconf-bin python3-mako sudo
#libunwind-dev



cp ffmpeg_debian.sh $1 && chmod +x $1/ffmpeg_debian.sh
cp ffmpeg-vulkan.patch $1

#mkdir $1/kkk && cp overlay/*.deb $1/kkk && \
#rm -f $1/kkk/mesa-opencl-icd_*.deb $1/kkk/mesa-teflon-delegate_*.deb $1/kkk/mesa-drm-shim_*.deb && \
#rm -f $1/kkk/libdrm-tests_*.deb 


	systemd-nspawn -D $1 --resolv-conf=replace-host -E DEBIAN_FRONTEND=noninteractive --as-pid2 /ffmpeg_debian.sh
cp $1/*.deb  overlay

if [ $mem_size -gt 13 ]; then
	umount $chroot_dir
	sleep 2
fi
