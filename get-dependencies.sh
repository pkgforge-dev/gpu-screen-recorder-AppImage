#!/bin/sh

set -eu

ARCH=$(uname -m)

echo "Installing package dependencies..."
echo "---------------------------------------------------------------"
pacman -Syu --noconfirm \
	cmake                   \
	libayatana-appindicator \
	libcap                  \
	libjpeg-turbo           \
	libxcursor              \
	libxdamage              \
	libxext                 \
	libxfixes               \
	libxi                   \
	libxcomposite           \
	libxrender              \
	libx11                  \
	libxrandr               \
	libxss                  \
	linux-api-headers       \
	meson                   \
	nasm                    \
	pipewire                \
	vulkan-headers          \
	zlib

if [ "$ARCH" = 'x86_64' ]; then
	pacman -Syu --noconfirm libva-intel-driver
fi

echo "Installing debloated packages..."
echo "---------------------------------------------------------------"
get-debloated-pkgs --add-common --prefer-nano intel-media-driver-mini

# build each gpu-screen-recorder binary manually
REPOS_SOURCE=https://repo.dec05eba.com
PATCHES_DIR=$(cd "$(dirname "$0")" && pwd)/patches
if [ ! -d "$PATCHES_DIR" ]; then
	>&2 echo "Missing patches directory: $PATCHES_DIR"
	exit 1
fi

build_gsr_bin() (
	repo=$1
	shift

	echo "Building $REPOS_SOURCE/$repo..."
	echo "---------------------------------------------------------------"
	git clone "$REPOS_SOURCE"/"$repo" ./"$repo"
	cd ./"$repo"

	git fetch --tags origin
	TAG=$(git tag --sort=-v:refname | grep -vi 'rc\|alpha\|beta' | head -1)
	git checkout "$TAG"

	for p in "$PATCHES_DIR"/"$repo"/*.patch; do
		[ -f "$p" ] || continue
		git apply --verbose "$p"
	done

	meson setup build --prefix=/usr --libdir=lib --buildtype=release "$@"
	meson compile -C build
	meson install -C build

	if [ "$repo" = 'gpu-screen-recorder' ]; then
		echo "$TAG" > ~/version
	fi
)

build_gsr_bin gpu-screen-recorder -Dsystemd=false -Dcapabilities=false \
	-Dffmpeg_shared=true -Dffmpeg_decoding=true
build_gsr_bin gpu-screen-recorder-notification
# quick-sharun can't deploy /usr/libexec, install the gsr-ui tools to /usr/lib
build_gsr_bin gpu-screen-recorder-ui --libexecdir=lib
build_gsr_bin gpu-screen-recorder-gtk

