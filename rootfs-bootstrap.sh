#!/bin/bash

set -eE
trap 'echo Error: in $0 on line $LINENO' ERR

if [ "$(id -u)" -ne 0 ]; then 
    echo "Please run as root"
    exit 1
fi

kernel=`ls kernel/linux*.deb|wc -l`
if [ $kernel -ne 3 ]; then
	echo "Build kernel first"
	exit 1
fi
set -x
#Bootstrap the system
rm -rf $1
rm -f overlay/debian.rootfs.tar.gz
mkdir $1
chroot_dir=$1
mem_size=`free --giga|grep Mem|awk '{print $2}'`
if [ $mem_size -gt 10 ]; then
	mount -t tmpfs -o size=10G tmpfs $chroot_dir
fi
rm -f wget-log* overlay/kernel_version

suite=$3
#suite=resolute
Uri=$2
#Uri="http://ports.ubuntu.com/ubuntu-ports"
	debootstrap --arch=arm64 $suite arm64 $Uri

export DEBIAN_FRONTEND=noninteractive
export DEBCONF_NONINTERACTIVE_SEEN=true
export  LC_ALL=C
export  LC_CTYPE=C
export  LANGUAGE=C
export  LANG=C 

#Setup DNS
echo "127.0.0.1 localhost" > $1/etc/hosts
echo "127.0.0.1 debian-desktop" > $1/etc/hosts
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

# kdump not install
#cat > "$1/etc/apt/preferences.d/no-kdump" << 'EOF'
#Package: kdump-tools
#Pin: release *
#Pin-Priority: -1
#EOF


#setup custom packages

systemd-nspawn -D $1 --resolv-conf=replace-host --as-pid2 apt-get update
systemd-nspawn -D $1 --resolv-conf=replace-host --as-pid2 apt-get -y upgrade
systemd-nspawn -D $1 --resolv-conf=replace-host --as-pid2 apt-get update
systemd-nspawn -D $1 --resolv-conf=replace-host --as-pid2 apt-get -y dist-upgrade

# もし他のパッケージでも同じように止まった場合は同じパターンで：
# echo 'パッケージ名 パッケージ名/質問キー boolean false' | debconf-set-selections
systemd-nspawn -D $1 \
  --resolv-conf=replace-host \
  --as-pid2 \
  --setenv=DEBIAN_FRONTEND=noninteractive \
  --setenv=DEBCONF_NONINTERACTIVE_SEEN=true \
  apt-get -y install labwc waybar pcmanfm-qt qterminal \
  qt6-wayland xdg-desktop-portal-wlr lightdm \
  pipewire pipewire-audio wireplumber pavucontrol \
  chrony fonts-noto-cjk grub-efi-arm64 openssh-client \
initramfs-tools vim cloud-guest-utils e2fsprogs sudo zenity apt-utils \
task-japanese locales firmware-linux firmware-realtek alsa-utils rsyslog vim libllvm22 \
fonts-font-awesome fonts-nerd-symbols grim slurp fcitx5 fcitx5-mozc \
network-manager network-manager-applet  python3-secretstorage \
adwaita-icon-theme adwaita-icon-theme-legacy oxygen-icon-theme \
  xfce4 xfce4-goodies
#  lxqt-core lxqt-wayland-session lxqt-config lxqt-policykit lxqt-notificationd 
#  mesa-vulkan-drivers libgl1-mesa-dri \
#firefox-esr-l10n-ja thunderbird-l10n-ja  task-gnome-desktop

# FFmpeg need
systemd-nspawn -D $1 --resolv-conf=replace-host --as-pid2 /bin/bash -c "apt-get install -y liblua5.2 libmujs-dev libsdl2-2.0-0 libopenal1 libsixel-bin libva-wayland2 libarchive13t64"
# libpciaccess-dev libegl-dev libglvnd-dev libgles-dev libx11-dev libglx-dev libdrm-dev"


systemd-nspawn -D $1 --resolv-conf=replace-host --as-pid2 apt-get -y purge cloud-init flash-kernel fwupd nano grub-efi-arm64 cinnamon lxqt-core lxqt-wayland-session lxqt-config lxqt-policykit lxqt-notificationd cinnamon-control-center-data cinnamon-control-center cinnamon-desktop-data cinnamon-l10n cinnamon-screensaver cinnamon-session-common cinnamon-session cinnamon-settings-daemon gir1.2-cinnamondesktop-3.0 libcinnamon-control-center1 libcinnamon-desktop4t64 libcinnamon-menu-3-0 libdbusmenu-lxqt0 liblxqt-backlight-helper liblxqt-l10n liblxqt2 lxqt-menu-data lxqt-qtplugin lxqt-session-l10n lxqt-session lxqt-sudo-l10n lxqt-sudo lxqt-system-theme lxqt-themes xdg-desktop-portal-lxqt
systemd-nspawn -D $1 --resolv-conf=replace-host --as-pid2 apt-get -y autoremove

systemd-nspawn -D $1 --resolv-conf=replace-host --as-pid2 apt-get update
systemd-nspawn -D $1 --resolv-conf=replace-host --as-pid2 apt-get -y upgrade

sed -i 's/#EXTRA_GROUPS=.*/EXTRA_GROUPS="video"/g' $1/etc/adduser.conf
sed -i 's/#ADD_EXTRA_GROUPS=.*/ADD_EXTRA_GROUPS=1/g' $1/etc/adduser.conf

systemd-nspawn -D $1 --resolv-conf=replace-host --as-pid2 useradd -m -s /bin/bash setupadmin
systemd-nspawn -D $1 --resolv-conf=replace-host --as-pid2 groupadd autologin
systemd-nspawn -D $1 --resolv-conf=replace-host --as-pid2 usermod -aG sudo,users,video,adm,autologin setupadmin
echo 'setupadmin ALL=(ALL:ALL) NOPASSWD: ALL' >> $1/etc/sudoers.d/setupadmin
sed -i 's/%sudo ALL=(ALL:ALL) ALL/%sudo ALL=(ALL:ALL) NOPASSWD: ALL/' $1/etc/sudoers

./ai-wayland.sh $1

tar zxf env.tar.gz -C $1/etc/skel/
echo "set mouse=" > $1/etc/skel/.vimrc

# kernel
mkdir $1/kkk 
cp -r kernel $1/kkk
rm -f overlay/libdrm-dev_*.deb overlay/libegl1-mesa-dev_*.deb overlay/libgbm-dev_*.deb && \
rm -f overlay/libgl1-mesa-dev_*.deb overlay/libgles2-mesa-dev_*.deb overlay/mesa-common-dev_*.deb && \
rm -f overlay/mesa-opencl-icd_*.deb overlay/mesa-teflon-delegate_*.deb overlay/mesa-drm-shim_*.deb && \
rm -f overlay/libdrm-tests_*.deb 
cp overlay/*.deb $1/kkk


systemd-nspawn -D $1 --resolv-conf=replace-host --as-pid2 /bin/bash -c "apt-get -y purge \$(dpkg --list | grep -Ei 'linux-image|linux-headers|linux-modules|linux-rockchip' | awk '{ print \$2 }')"
systemd-nspawn -D $1 --resolv-conf=replace-host --as-pid2 /bin/bash -c "cd kkk && dpkg -i *.deb && dpkg -i kernel/*.deb"

rm -rf $1/kkk

kernel_version="`ls -1 $1/boot/vmlinu?-*|sed 's#-# #g' | awk '{ print $2 }'|head -1`"
echo "kernel_version=$kernel_version" > overlay/kernel_version
# install U-Boot
systemd-nspawn -D $1 --resolv-conf=replace-host --as-pid2 apt-get -y install u-boot-tools u-boot-menu

# Default kernel command line arguments
echo -n "rootwait rw console=ttyS2,1500000 console=tty1 cgroup_enable=cpuset cgroup_memory=1 cgroup_enable=memory" > $1/etc/kernel/cmdline
echo -n " quiet splash plymouth.ignore-serial-consoles audit=0" >> $1/etc/kernel/cmdline

# Override u-boot-menu config
mkdir -p $1/usr/share/u-boot-menu/conf.d
cat << 'EOF' > $1/usr/share/u-boot-menu/conf.d/debian.conf
U_BOOT_UPDATE="true"
U_BOOT_PROMPT="1"
U_BOOT_PARAMETERS="$(cat /etc/kernel/cmdline)"
U_BOOT_TIMEOUT="20"
EOF

rm -f $1/var/lib/dbus/machine-id
true > $1/etc/machine-id
touch $1/var/log/syslog
chown root:adm $1/var/log/syslog
systemd-nspawn -D $1 --resolv-conf=replace-host --as-pid2 ssh-keygen -A
# debug
echo "linux-version"
systemd-nspawn -D $1 --resolv-conf=replace-host --as-pid2 linux-version list


systemd-nspawn -D $1 --resolv-conf=replace-host --as-pid2 apt-get -y autoremove
systemd-nspawn -D $1 --resolv-conf=replace-host --as-pid2 apt-get  clean

# lightdm greeter-hide-users
sed -i "s/greeter-hide-users=true/greeter-hide-users=false/" ./$1/usr/share/lightdm/lightdm.conf.d/01_debian.conf
echo "NoDisplay=true" >>  ./$1/usr/share/xsessions/cinnamon.desktop
echo "NoDisplay=true" >>  ./$1/usr/share/xsessions/cinnamon2d.desktop
echo "NoDisplay=true" >>  ./$1/usr/share/xsessions/lxqt.desktop
echo "NoDisplay=true" >>  ./$1/usr/share/xsessions/xfce.desktop
echo "NoDisplay=true" >>  ./$1/usr/share/wayland-sessions/cinnamon-wayland.desktop

rm -f wget-log*
rm -f $1/boot/*.old
#tar the rootfs
rootfs="overlay/debian.rootfs.tar.gz"
echo "rootfs=$rootfs" > overlay/rootfs
cd $1
rm -rf ../$rootfs
sync
echo " Now create $rootfs "
tar -zcf ../$rootfs --xattrs --xattrs-include='*' ./*
cd ..
echo "DISK usage"
df $1  
# Exit trap is no longer needed
trap '' EXIT
if [ $mem_size -gt 10 ]; then
	umount $1
	sleep 2
fi
exit 0
