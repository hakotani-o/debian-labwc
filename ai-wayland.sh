#!/bin/bash
set -eE

mkdir -p ./$1/usr/local/bin
cp ./firstboot-growroot.sh ./$1/usr/local/bin
chmod +x ./$1/usr/local/bin/firstboot-growroot.sh


# ① 【SDDM対応】setupadmin の自動ログインを設定
# SDDMは conf.d 形式で設定を流し込むのがArchの標準で、スマートです
#mkdir -p ./$1/etc/sddm.conf.d
#cat << 'EOF_SDDM' > ./$1/etc/sddm.conf.d/autologin.conf
#[Autologin]
#User=setupadmin
##Session=lxqt-wayland.desktop
#Session=labwc.desktop
#EOF_SDDM

# LightDM
mkdir -p ./$1/etc/lightdm/lightdm.conf.d/
cat << 'EOF_LIGHTDM' > ./$1/etc/lightdm/lightdm.conf.d/99-custom.conf
[Seat:*]
autologin-guest=false
autologin-user=setupadmin
autologin-user-timeout=0
autologin-session=labwc
EOF_LIGHTDM


# ③ ウィザードスクリプトの配置（Debian + LXQt + labwc 対応版）
cat << 'EOF' > ./$1/usr/local/bin/gui-wizard.sh
#!/bin/bash

exec > >(tee -a $HOME/wizard.log) 2>&1

export GDK_BACKEND=wayland
export XDG_RUNTIME_DIR=/run/user/$(id -u)
export DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$(id -u)/bus
export LANG=C.UTF-8


# ========================================================
# 1. 新規ユーザー作成（Debian用 sudo グループ付与）
# ========================================================
while true; do
    NEW_USER=$(zenity --title="Initial Setup" --entry --text="User name:" --width=400)
    if [ -n "$NEW_USER" ]; then
        break
    fi
    zenity --warning --text="User Name" --width=300
done

while true; do
    PASS1=$(zenity --entry --hide-text --title="Initial Setup" --text="Pass word 1:" --width=400)
    PASS2=$(zenity --entry --hide-text --title="Initial Setup" --text="Pass word 2:" --width=400)
    if [ "$PASS1" = "$PASS2" ] && [ -n "$PASS1" ]; then
        break
    fi
    zenity --error --text="Miss Pass word" --width=350
done

sudo useradd -m -s /bin/bash "$NEW_USER"
sudo usermod -aG sudo,users,video,adm,audio,plugdev,autologin "$NEW_USER"
echo "$NEW_USER:$PASS1" | sudo chpasswd

# ========================================================
# 2. タイムゾーンの選択・設定
# ========================================================
SELECTED_TZ=$(awk '/^[^#]/ {print $3}' /usr/share/zoneinfo/zone.tab | sort | \
zenity --list \
  --title="Setup -  Time zone" \
  --text="Select Time zone:" \
  --column="Time zone" \
  --width=400 --height=450)

if [ -n "$SELECTED_TZ" ]; then
    sudo timedatectl set-timezone "$SELECTED_TZ" 2>/dev/null || sudo ln -sf /usr/share/zoneinfo/"$SELECTED_TZ" /etc/localtime
fi

# ========================================================
# 3. キーボードレイアウトの選択・設定（labwc + X11対応）
# ========================================================
RAW_KEYMAP=$(zenity --list \
  --title="Setup - Keyboard" \
  --text="Keyboard layout:" \
  --column="Keyboard Layout" \
  "jp | Japanese layout (jp)" \
  "us | US layout (us)" \
  "uk | UK layout (uk)" \
  --width=500 --height=300)

SELECTED_KEYMAP=$(echo "$RAW_KEYMAP" | cut -d' ' -f1)

if [ -n "$SELECTED_KEYMAP" ]; then
    sudo localectl set-x11-keymap "$SELECTED_KEYMAP"
    echo "XKB_DEFAULT_LAYOUT=$SELECTED_KEYMAP" | sudo tee -a /etc/environment
    echo "XKB_DEFAULT_MODEL=pc105" | sudo tee -a /etc/environment
    sudo sed -i "s/XKB_DEFAULT_LAYOUT=jp/XKB_DEFAULT_LAYOUT=$SELECTED_KEYMAP/" /home/$NEW_USER/.config/labwc/environment
fi

# ========================================================
# 4. システム言語（LANG）の選択・設定（Debian標準方式）
# ========================================================
RAW_LANG=$(zenity --list \
  --title="Setup - LANG Locale" \
  --text="System Language (LANG) :" \
  --column="Language" \
  "ja_JP.UTF-8 | Japanese (ja_JP.UTF-8)" \
  "en_US.UTF-8 | English (en_US.UTF-8)" \
  --width=500 --height=300)

SELECTED_LANG=$(echo "$RAW_LANG" | cut -d' ' -f1)

if [ -n "$SELECTED_LANG" ]; then
    echo "LANG=$SELECTED_LANG" | sudo tee -a /etc/environment
    sudo sed -i "s/^# *$SELECTED_LANG/$SELECTED_LANG/" /etc/locale.gen
    sudo locale-gen
    sudo update-locale LANG="$SELECTED_LANG"
    sudo sed -i "s/LANG=ja_JP.UTF-8/LANG=$SELECTED_LANG/" /home/$NEW_USER/.config/labwc/environment
fi

# ========================================================
# 5.  Autologin labwc/xfce
# ========================================================

# Target username (change as needed, or retrieve from another zenity prompt)
TARGET_USER="$NEW_USER"
CONF_DIR="/etc/lightdm/lightdm.conf.d"
CONF_FILE="${CONF_DIR}/99-custom.conf"


# 1. Select Autologin (Enable / Disable)
AUTOLOGIN=$(zenity --list \
    --title="Initial Setup (1/2) - Autologin" \
    --text="Do you want user '${TARGET_USER}' to log in automatically at startup?" \
    --radiolist \
    --column="Select" --column="Option" --column="Description" \
    TRUE  "ON"  "Enable autologin" \
    FALSE "OFF" "Disable autologin (require password)" \
    --width=480 --height=220)

# Exit if cancelled (ESC or close button)
#[ -z "$AUTOLOGIN" ] && exit 1

# 2. Select Desktop Session
# Note: Make sure the session names match the .desktop filenames in /usr/share/wayland-sessions/
if [ "$AUTOLOGIN" = "ON" ]; then
SESSION=$(zenity --list \
    --title="Initial Setup (2/2) - Desktop Session" \
    --text="Please select the Wayland session to use:" \
    --radiolist \
    --column="Select" --column="Session" --column="Description" \
    TRUE  "labwc"        "labwc (Lightweight Wayland compositor)" \
    FALSE "xfce-wayland" "Xfce (Wayland session)" \
    --width=480 --height=220)
fi
# Exit if cancelled
#[ -z "$SESSION" ] && exit 1

#if [ "$AUTOLOGIN" = "ON" ]; then
#sudo tee "$CONF_FILE" > /dev/null <<EOF
#[Seat:*]
#autologin-user=${TARGET_USER}
#autologin-user-timeout=0
#autologin-session=${SESSION}
#user-session=${SESSION}
#EOF
#fi
#if [ "$AUTOLOGIN" != "ON" ]; then
#sudo tee "$CONF_FILE" > /dev/null <<EOF
#[Seat:*]
#user-session=${SESSION}
#EOF
#fi

if [ "$AUTOLOGIN" = "ON" ]; then
{
	echo "[Seat:*]"
	echo "autologin-user=${TARGET_USER}"
	echo "autologin-user-timeout=0"
	echo "autologin-session=${SESSION}"
	echo "user-session=${SESSION}"
} | sudo tee "$CONF_FILE" > /dev/null
else
#{
#	echo "[Seat:*]"
#	echo "user-session=${SESSION}"
#} | sudo tee "$CONF_FILE" > /dev/null
	sudo rm "$CONF_FILE"
fi

#echo "Configuration completed (Autologin: ${AUTOLOGIN}, Session: ${SESSION})"


# ========================================================
# 6. 後片付けと再起動
# ========================================================
sudo cp  /etc/sudoers.d/setupadmin /etc/sudoers.d/$NEW_USER
sudo rm -rf /home/setupadmin/.config
sudo systemctl enable setup-cleanup.service

zenity --info --text="Reboot ?" --width=300
sudo rm -f /etc/xdg/autostart/first-boot-wizard.desktop
sudo reboot
EOF

# OS自動判定（/etc/os-release を読むだけなのでシンプル）
#. /etc/os-release

#if [ "$ID" = "arch" ]; then
#    ADMIN_GROUP="wheel"
#else
#    ADMIN_GROUP="sudo"
#fi

# ユーザー作成もこれ1行で両対応
#sudo useradd -m -s /bin/bash -G "$ADMIN_GROUP,users,video" "$NEW_USER"

#EOF

# 実行権限を付与
chmod +x ./$1/usr/local/bin/gui-wizard.sh

# 6 setupadmin 削除
cat << 'EOF_SETUPADMIN' > ./$1/etc/systemd/system/setup-cleanup.service
[Unit]
Description=First Boot Cleanup Service
After=systemd-user-sessions.service

[Service]
Type=oneshot
# setupadmin のプロセスを強制終了したあと、ユーザーとホームディレクトリ>を完全削除し、このサービス自体を無効化
ExecStart=/usr/bin/bash -c "pkill -u setupadmin; userdel -r setupadmin; systemctl disable setup-cleanup.service; rm -f /etc/sudoers.d/setupadmin"
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF_SETUPADMIN


# 3. systemd サービスファイルの作成
cat << EOF4 > ./$1/etc/systemd/system/firstboot-growroot.service
[Unit]
Description=First Boot Root Partition Resizer
After=local-fs.target
Before=multi-user.target

[Service]
Type=oneshot
ExecStart=/usr/local/bin/firstboot-growroot.sh
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF4

# 【Xfce Wayland対応】SDDM用のセッションファイルを作成
#mkdir -p ./mnt/usr/share/wayland-sessions
#cat << 'EOF_XFCE_WAY' > ./mnt/usr/share/wayland-sessions/xfce-wayland.desktop
#[Desktop Entry]
#Version=1.0
#Name=Xfce (Wayland)
#Comment=Run Xfce with Labwc backend
#Exec=startxfce4 --wayland
#Type=Application
#DesktopNames=XFCE
#EOF_XFCE_WAY


mkdir -p $1/home/setupadmin/.config/labwc
echo "/usr/local/bin/gui-wizard.sh&" > $1/home/setupadmin/.config/labwc/autostart

#move disk_image.sh chown -R setupadmin:setupadmin $1/home/setupadmin

echo "ELECTRON_OZONE_PLATFORM_HINT=wayland" >> ./$1/etc/environment
echo "QT_QPA_PLATFORM=wayland" >> ./$1/etc/environment
echo "XDG_SESSION_TYPE=wayland" >> ./$1/etc/environment

