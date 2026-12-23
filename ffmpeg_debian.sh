#!/bin/bash
set -e # エラーが発生したらその時点で停止
set -x

export DEBEMAIL="user@localhost"
export DEBFULLNAME="Panthor Builder"
export DEB_CFLAGS_APPEND="-O2 -mcpu=cortex-a76.cortex-a55+crypto+dotprod+nosve -fno-plt"
export DEB_CXXFLAGS_APPEND="-O2 -mcpu=cortex-a76.cortex-a55+crypto+dotprod+nosve -fno-plt"

# 1. 作業用のディレクトリを作成して移動

# 最新 ffmpeg ソース（例: GitHubからcloneしたもの）
git clone \
  --branch rk3588-hevc-rps-controls \
  --single-branch \
  https://github.com/ryanfitz/FFmpeg.git \
  ffmpeg-v4l2request

# 2. 依存関係のインストールと、公式ソースコードのダウンロード
apt update
apt install -y \
  build-essential git pkg-config meson ninja-build python3 python3-jinja2 \
  linux-libc-dev v4l-utils media-types \
  libdrm-dev libudev-dev libdisplay-info-dev \
  libegl1-mesa-dev libgles2-mesa-dev libgbm-dev libvulkan-dev \
  libwayland-dev wayland-protocols libxkbcommon-dev \
  libass-dev libasound2-dev libpulse-dev libpipewire-0.3-dev \
  libuchardet-dev libarchive-dev libjpeg-dev liblcms2-dev \
  liblua5.2-dev \
  zlib1g-dev libbz2-dev liblzma-dev \
  glslang-dev glslang-tools devscripts dpkg-dev fakeroot wget equivs \
  python3-glad

apt-get install -y --no-install-recommends \
    meson ninja-build pkg-config python3-docutils ca-certificates debhelper \
    devscripts fakeroot \
    libasound2-dev libjack-jackd2-dev libpipewire-0.3-dev libpulse-dev \
    libsdl2-dev libsndio-dev libopenal-dev \
    libdrm-dev libgbm-dev libegl-dev libgl-dev libgles-dev libvulkan-dev \
    libplacebo-dev libdisplay-info-dev libva-dev libvdpau-dev libwayland-dev \
    wayland-protocols libx11-dev libxext-dev libxfixes-dev libxkbcommon-dev \
    libxpresent-dev libxrandr-dev libxss-dev libxv-dev \
    libarchive-dev libass-dev libbluray-dev libcaca-dev libcdio-dev \
    libcdio-paranoia-dev libdvdnav-dev libjpeg-dev liblcms2-dev \
    librubberband-dev libsixel-dev libuchardet-dev libzimg-dev zlib1g-dev \
    liblua5.2-dev libmujs-dev ladspa-sdk libv4l-dev v4l-utils qv4l2

# debian sid ffmpeg source package
apt-get install -y clang glslang-tools flite1-dev ladspa-sdk \
    libaom-dev libaribb24-dev libass-dev libbluray-dev \
    libbs2b-dev libbz2-dev libcdio-paranoia-dev libchromaprint-dev \
    libcodec2-dev libcurl4-gnutls-dev libdav1d-dev libdvdnav-dev \
    libdvdread-dev libdc1394-dev libdrm-dev libfontconfig-dev \
    libfreetype-dev libfribidi-dev libgme-dev libgnutls28-dev \
    libgsm1-dev libharfbuzz-dev \
    libjack-jackd2-dev libjxl-dev liblilv-dev liblzma-dev libmp3lame-dev \
    libmysofa-dev libopenal-dev libopencore-amrnb-dev libopencore-amrwb-dev \
    libopenjp2-7-dev libopenmpt-dev libopus-dev libplacebo-dev libpulse-dev \
    librabbitmq-dev librav1e-dev librist-dev librubberband-dev librsvg2-dev \
    libsctp-dev libsdl2-dev libshine-dev libsmbclient-dev libsnappy-dev \
    libsoxr-dev libspeex-dev libsrt-gnutls-dev libssh-dev libsvtav1enc-dev \
    libtesseract-dev libtheora-dev libtwolame-dev libva-dev libvdpau-dev \
    libvidstab-dev libvo-amrwbenc-dev libvorbis-dev libvpx-dev libvulkan-dev \
    libwebp-dev libx264-dev libx265-dev libxcb-shape0-dev libxcb-shm0-dev \
    libxcb-xfixes0-dev libxml2-dev libxv-dev libxvidcore-dev libzimg-dev \
    libzmq3-dev libzvbi-dev ocl-icd-opencl-dev pkgconf spirv-headers texinfo \
    nasm zlib1g-dev cleancss doxygen node-less tree
#libvapoursynth-dev frei0r-plugins-dev frei0r-plugins libiec61883-dev libavc1394-dev 

# debian sid mpv source package
apt-get install -y libarchive-dev libasound2-dev libass-dev libavcodec-dev \
    libavdevice-dev libavfilter-dev libavformat-dev libavutil-dev \
    libbluray-dev libcdio-dev libcdio-paranoia-dev libcurl4-gnutls-dev \
    libdisplay-info-dev libdrm-dev libdvdnav-dev libdvdread-dev libegl-dev \
    libgbm-dev libgl-dev libjack-dev libjpeg-dev liblcms2-dev \
    libluajit-5.1-dev liblua5.2-dev libmujs-dev libpipewire-0.3-dev \
    libplacebo-dev libpulse-dev librubberband-dev libsixel-dev libsndio-dev \
    libswscale-dev libuchardet-dev libva-dev libvdpau-dev libvulkan-dev \
    libwayland-dev libx11-dev libxinerama-dev libxkbcommon-dev \
    libxpresent-dev libxrandr-dev libxss-dev libxv-dev libzimg-dev meson \
    ninja-build python3-docutils wayland-protocols zlib1g-dev

cd ffmpeg-v4l2request
patch -p1 -i /ffmpeg-vulkan.patch
mkdir -p /opt/v4l2player
chown -R "$USER":"$USER" /opt/v4l2player

./configure \
  --prefix=/opt/v4l2player \
  --bindir=/opt/v4l2player/bin \
  --libdir=/opt/v4l2player/lib \
  --shlibdir=/opt/v4l2player/lib \
  --incdir=/opt/v4l2player/include \
  --pkgconfigdir=/opt/v4l2player/lib/pkgconfig \
  --enable-shared \
  --disable-static \
  --enable-pic \
  --enable-libdrm \
  --disable-doc \
  --disable-debug \
    --disable-stripping \
    --disable-amf \
    --disable-avisynth \
    --disable-cuda-llvm \
    --enable-fontconfig \
    --disable-frei0r \
    --enable-gmp \
    --enable-gnutls \
    --enable-gpl \
    --enable-ladspa \
    --enable-libaom \
    --enable-libass \
    --enable-libbluray \
    --enable-libbs2b \
    --enable-libdav1d \
    --enable-libdrm \
    --enable-libdvdnav \
    --enable-libdvdread \
    --enable-libfreetype \
    --enable-lcms2 \
    --enable-libfribidi \
    --enable-libgsm \
    --enable-libharfbuzz \
    --disable-libiec61883 \
    --enable-libjack \
    --enable-libjxl \
    --disable-libmodplug \
    --enable-libmp3lame \
    --enable-libopencore_amrnb \
    --enable-libopencore_amrwb \
    --enable-libopenjpeg \
    --enable-libopenmpt \
    --enable-libopus \
    --enable-libplacebo \
    --enable-libpulse \
    --enable-librsvg \
    --enable-librubberband \
    --enable-libsnappy \
    --enable-libsoxr \
    --enable-libspeex \
    --enable-libsrt \
    --enable-libssh \
    --enable-libtheora \
    --enable-librist \
    --enable-libv4l2 \
    --enable-libvidstab \
    --enable-libvorbis \
    --enable-libvpx \
    --enable-libwebp \
    --enable-libx264 \
    --enable-libx265 \
    --enable-libxcb \
    --enable-libxml2 \
    --enable-libxvid \
    --enable-libzimg \
    --enable-libzmq \
    --disable-nvdec \
    --disable-nvenc \
    --enable-opencl \
    --enable-shared \
    --disable-vapoursynth \
    --enable-version3 \
    --enable-vulkan \
--extra-ldflags="-Wl,-rpath,/opt/v4l2player/lib"


make -j"$(nproc)"
make checkheaders
make install
export LD_LIBRARY_PATH=/opt/v4l2player/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}

/opt/v4l2player/bin/ffmpeg -version
/opt/v4l2player/bin/ffmpeg -hide_banner -hwaccels

mkdir /pkg
cd ..


# 作業ディレクトリの作成

# ソースのダウンロード
git clone \
  --branch rk3588-nv15-gpu-next \
  --single-branch \
  https://github.com/ryanfitz/mpv-rockchip.git \
  mpv-v4l2request
cd mpv-v4l2request
git clone https://code.videolan.org/videolan/libplacebo.git subprojects/libplacebo
git -C subprojects/libplacebo checkout 22ee762e8e0890fc54068beb670310f0edce7263

export PKG_CONFIG_PATH=/opt/v4l2player/lib/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}
export LD_LIBRARY_PATH=/opt/v4l2player/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}


    meson setup build \
        --prefix="/opt/v4l2player" \
        --libdir=lib \
        --buildtype=release \
        -Dgpl='true' \
        -Dcplayer='true' \
        -Dlibmpv='true' \
        -Dbuild-date='false' \
        -Dtests='false' \
        -Dfuzzers='false' \
        \
        -Dcdda='enabled' \
        -Dcplugins='enabled' \
        -Ddvbin='enabled' \
        -Ddvdnav='enabled' \
        -Diconv='enabled' \
        -Djavascript='enabled' \
        -Dlcms2='enabled' \
        -Dlibarchive='enabled' \
        -Dlibavdevice='enabled' \
        -Dlibbluray='enabled' \
        -Dlua='auto' \
        \
        -Dpthread-debug='disabled' \
        -Drubberband='enabled' \
        -Dsdl2-gamepad='disabled' \
        -Dsubrandr='disabled' \
        -Duchardet='enabled' \
        -Duwp='disabled' \
        -Dvapoursynth='disabled' \
        -Dvector='enabled' \
        -Dwin32-threads='disabled' \
        -Dx11-clipboard='disabled' \
        -Dzimg='enabled' \
        -Dzlib='enabled' \
        \
        -Dalsa='enabled' \
        -Daudiounit='disabled' \
        -Dcoreaudio='disabled' \
        -Davfoundation='disabled' \
        -Djack='enabled' \
        -Dopenal='enabled' \
        -Daudiotrack='disabled' \
        -Daaudio='disabled' \
        -Dopensles='disabled' \
        -Doss-audio='disabled' \
        -Dpipewire='enabled' \
        -Dpulse='enabled' \
        -Dsdl2-audio='disabled' \
        -Dsndio='enabled' \
        -Dwasapi='disabled' \
        \
        -Damf='disabled' \
        -Dcaca='enabled' \
        -Dcocoa='disabled' \
        -Dd3d11='disabled' \
        -Ddirect3d='disabled' \
        -Ddmabuf-wayland='enabled' \
        -Ddrm='enabled' \
        -Degl='enabled' \
        -Degl-android='disabled' \
        -Degl-angle='disabled' \
        -Degl-angle-lib='disabled' \
        -Degl-angle-win32='disabled' \
        -Degl-drm='enabled' \
        -Degl-wayland='enabled' \
        -Degl-x11='disabled' \
        -Dgbm='enabled' \
        -Dgl='enabled' \
        -Dgl-cocoa='disabled' \
        -Dgl-dxinterop='disabled' \
        -Dgl-win32='disabled' \
        -Dgl-x11='disabled' \
        -Djpeg='enabled' \
        -Dsdl2-video='disabled' \
        -Dshaderc='disabled' \
        -Dsixel='enabled' \
        -Dspirv-cross='disabled' \
        -Dplain-gl='enabled' \
        -Dvdpau='disabled' \
        -Dvdpau-gl-x11='disabled' \
        -Dvaapi='enabled' \
        -Dvaapi-drm='enabled' \
        -Dvaapi-wayland='enabled' \
        -Dvaapi-win32='disabled' \
        -Dvaapi-x11='disabled' \
        -Dvulkan='enabled' \
        -Dwayland='enabled' \
        -Dx11='disabled' \
        -Dxv='disabled' \
        -Dv4l2request='enabled' \
        \
        -Dandroid-media-ndk='disabled' \
        -Dcuda-hwaccel='disabled' \
        -Dcuda-interop='disabled' \
        -Dd3d-hwaccel='disabled' \
        -Dd3d9-hwaccel='disabled' \
        -Dgl-dxinterop-d3d9='disabled' \
        -Dios-gl='disabled' \
        -Dvideotoolbox-gl='disabled' \
        -Dvideotoolbox-pl='disabled' \
        \
        -Dmacos-10-15-4-features='disabled' \
        -Dmacos-11-features='disabled' \
        -Dmacos-11-3-features='disabled' \
        -Dmacos-12-features='disabled' \
        -Dmacos-cocoa-cb='disabled' \
        -Dmacos-media-player='disabled' \
        -Dmacos-touchbar='disabled' \
        -Dswift-build='disabled' \
        -Dswift-flags='disabled' \
        \
        -Dhtml-build='disabled' \
        -Dmanpage-build='enabled' \
        -Dpdf-build='disabled' \
-Dc_link_args="-Wl,-rpath,/opt/v4l2player/lib"

ninja -C build

LD_LIBRARY_PATH=/opt/v4l2player/lib ./build/mpv --version
LD_LIBRARY_PATH=/opt/v4l2player/lib ./build/mpv --no-config --hwdec=help

meson install -C build


cd /pkg
cp -r /opt .

mkdir -p DEBIAN && touch DEBIAN/control
mkdir -p debian && touch debian/control
touch DEBIAN/control
touch debian/control

# 1. 自前ビルドした .so ファイルから shlibs.local を自動生成する
# (objdump で SONAME を抜き出し、自パッケージ名 "v4l2request-ffmpeg-mpv-debian-forky" に紐付ける)
: > debian/shlibs.local
for so in ./opt/v4l2player/lib/*.so*; do
  # 実体ファイルのみ対象（シンボリックリンクは除外）
  if [ -f "$so" ] && [ ! -L "$so" ]; then
    soname=$(objdump -p "$so" | awk '/SONAME/ {print $2}')
    if [ -n "$soname" ]; then
      # 例: libavcodec.so.63 -> libavcodec 63 v4l2request-ffmpeg-mpv-debian-forky
      libname=$(echo "$soname" | sed -E 's/\.so\..*$//')
      libver=$(echo "$soname" | sed -E 's/^.*\.so\.//')
      echo "$libname $libver v4l2request-ffmpeg-mpv-debian-forky" >> debian/shlibs.local
    fi
  fi
done

# -l で自前のlibディレクトリを指定し、binとlib内の全バイナリ・.soを解析
dpkg-shlibdeps -O -l./opt/v4l2player/lib \
  ./opt/v4l2player/bin/* \
  ./opt/v4l2player/lib/*.so* > aaa



cat << 'EOF' > DEBIAN/control
Package: v4l2request-ffmpeg-mpv-debian-forky 
Version: 1.0.2
Section: utils
Priority: optional
Architecture: arm64
Maintainer: Your Name <you@example.com>
Description: ffmpeg mpv V4L2-request package
EOF

sed -i "s/shlibs:Depends=/Depends: /" aaa
cat aaa >> DEBIAN/control

cd /
fakeroot dpkg-deb --build pkg /

