#!/bin/sh
# Install the C library for a Ura package. ura install installs the Ura package.
# Makefile sets HAS, APT, DNF, PACMAN, ZYPPER, BREW, CHOCO, WINGET, COPY, INSTALL.
# Writes found libraries into ./native so URA_LIBC can point here.

set -e
ROOT=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
cd "$ROOT"
mkdir -p native

OS=linux
ARCH=x86_64
uname_s=$(uname -s 2>/dev/null || echo unknown)
uname_m=$(uname -m 2>/dev/null || echo unknown)
case "$uname_s" in
    Darwin) OS=macos ;;
    Linux) OS=linux ;;
    MINGW*|MSYS*|CYGWIN*|Windows_NT) OS=windows ;;
    *)
        case "$(uname -o 2>/dev/null || true)" in
            Msys|Cygwin) OS=windows ;;
        esac
        ;;
esac
case "$uname_m" in
    x86_64|amd64|AMD64) ARCH=x86_64 ;;
    aarch64|arm64|ARM64) ARCH=arm64 ;;
    armv7l|armv6l|armhf|arm) ARCH=arm ;;
    i686|i386|x86) ARCH=i686 ;;
    riscv64) ARCH=riscv64 ;;
    ppc64le|ppc64el) ARCH=ppc64le ;;
    s390x) ARCH=s390x ;;
    *) ARCH=$uname_m ;;
esac

jobs() {
    if command -v nproc >/dev/null 2>&1; then
        nproc
    elif command -v sysctl >/dev/null 2>&1; then
        sysctl -n hw.ncpu 2>/dev/null || echo 2
    else
        echo 2
    fi
}

lib_dirs() {
    echo "$ROOT/native"
    echo "$ROOT"
    [ -n "$LIBDIRS" ] && echo "$LIBDIRS" | tr ':;' '\n\n'
    [ -n "$URA_LIBC" ] && echo "$URA_LIBC" | tr ':;' '\n\n'
    [ -n "$LLAMA" ] && echo "$LLAMA/build/bin"
    [ -n "$LLAMA" ] && echo "$LLAMA/build/lib"
    [ -n "$LLAMA" ] && echo "$LLAMA/build/Release"
    echo "/usr/local/lib"
    echo "/usr/lib"
    echo "/usr/lib64"
    echo "/opt/homebrew/lib"
    echo "/usr/lib/${ARCH}-linux-gnu"
    echo "/usr/lib/x86_64-linux-gnu"
    echo "/usr/lib/aarch64-linux-gnu"
    echo "/usr/lib/arm-linux-gnueabihf"
    echo "/usr/lib/i386-linux-gnu"
    echo "/usr/lib/riscv64-linux-gnu"
    echo "/usr/lib/ppc64le-linux-gnu"
    echo "/usr/lib/s390x-linux-gnu"
    echo "/usr/lib/llvm-18/lib"
    echo "/usr/lib/llvm-17/lib"
    echo "/usr/lib/llvm-16/lib"
    echo "/usr/lib/llvm-15/lib"
    echo "/usr/lib/llvm-14/lib"
    echo "/usr/lib/llvm-12/lib"
    echo "/usr/local/opt/llvm/lib"
    echo "/opt/homebrew/opt/llvm/lib"
    echo "/Library/Frameworks"
    echo "/usr/local/cuda/lib64"
    echo "/usr/local/cuda/lib"
    echo "/opt/cuda/lib64"
    echo "C:/Windows/System32"
    echo "/c/Windows/System32"
    echo "/mingw64/bin"
    echo "/mingw64/lib"
    echo "/usr/x86_64-w64-mingw32/lib"
}

matches_lib() {
    file=$1
    name=$2
    base=$(basename "$file")
    case "$base" in
        lib${name}.so|lib${name}.so.*|lib${name}-*.so|lib${name}-*.so.*) return 0 ;;
        lib${name}.dylib|lib${name}.*.dylib|lib${name}-*.dylib) return 0 ;;
        lib${name}.dll|${name}.dll|lib${name}-*.dll|${name}-*.dll) return 0 ;;
    esac
    return 1
}

find_lib() {
    name=$1
    for dir in $(lib_dirs); do
        [ -n "$dir" ] && [ -d "$dir" ] || continue
        for file in "$dir"/lib${name}* "$dir"/${name}.dll "$dir"/${name}-*.dll; do
            [ -e "$file" ] || continue
            if matches_lib "$file" "$name"; then
                echo "$file"
                return 0
            fi
        done
    done
    return 1
}

has_all() {
    missing=0
    for name in $HAS; do
        if [ -z "$(find_lib "$name" || true)" ]; then
            missing=1
        fi
    done
    [ "$missing" -eq 0 ]
}

copy_found() {
    for name in $HAS $COPY; do
        [ -n "$name" ] || continue
        for dir in $(lib_dirs); do
            [ -n "$dir" ] && [ -d "$dir" ] || continue
            for file in "$dir"/lib${name}* "$dir"/${name}.dll "$dir"/${name}-*.dll; do
                [ -e "$file" ] || continue
                matches_lib "$file" "$name" || continue
                dest="$ROOT/native/$(basename "$file")"
                if [ "$file" != "$dest" ]; then
                    rm -f "$dest"
                    cp -a "$file" "$dest" 2>/dev/null || cp "$file" "$dest"
                fi
            done
        done
    done
}

pkg_manager() {
    if [ "$OS" = macos ] && command -v brew >/dev/null 2>&1; then
        echo brew
        return
    fi
    if [ "$OS" = windows ]; then
        command -v winget >/dev/null 2>&1 && echo winget && return
        command -v choco >/dev/null 2>&1 && echo choco && return
        command -v scoop >/dev/null 2>&1 && echo scoop && return
        command -v pacman >/dev/null 2>&1 && echo pacman && return
    fi
    for manager in apt-get dnf pacman zypper apk brew; do
        command -v "$manager" >/dev/null 2>&1 && echo "$manager" && return
    done
}

extract_debs() {
    tmp=$1
    for deb in "$tmp"/*.deb; do
        [ -e "$deb" ] || continue
        if command -v dpkg-deb >/dev/null 2>&1; then
            dpkg-deb -x "$deb" "$tmp/root"
        else
            mkdir -p "$tmp/deb"
            (cd "$tmp/deb" && ar x "$deb" && tar -xf data.tar.* )
            cp -a "$tmp/deb/usr" "$tmp/root/" 2>/dev/null || true
        fi
    done
}

pull_apt() {
    tmp=$(mktemp -d)
    mkdir -p "$tmp/root"
    # shellcheck disable=SC2086
    (cd "$tmp" && apt-get download $APT) || {
        rm -rf "$tmp"
        return 1
    }
    extract_debs "$tmp"
    for dir in "$tmp/root/usr/lib" "$tmp/root/usr/lib/${ARCH}-linux-gnu" \
        "$tmp/root/usr/lib/x86_64-linux-gnu" "$tmp/root/usr/lib/aarch64-linux-gnu" \
        "$tmp/root/usr/lib64" "$tmp/root/lib"; do
        [ -d "$dir" ] || continue
        cp -a "$dir"/lib* "$ROOT/native/" 2>/dev/null || true
    done
    rm -rf "$tmp"
}

pull_dnf() {
    tmp=$(mktemp -d)
    mkdir -p "$tmp/root"
    # shellcheck disable=SC2086
    (cd "$tmp" && dnf download $DNF) || {
        rm -rf "$tmp"
        return 1
    }
    for rpm in "$tmp"/*.rpm; do
        [ -e "$rpm" ] || continue
        (cd "$tmp/root" && rpm2cpio "$rpm" | cpio -idm >/dev/null 2>&1) || true
    done
    for dir in "$tmp/root/usr/lib64" "$tmp/root/usr/lib" "$tmp/root/usr/lib/${ARCH}-linux-gnu"; do
        [ -d "$dir" ] || continue
        cp -a "$dir"/lib* "$ROOT/native/" 2>/dev/null || true
    done
    rm -rf "$tmp"
}

install_pkgs() {
    manager=$(pkg_manager)
    [ -n "$manager" ] || return 1
    case "$manager" in
        apt-get)
            if [ -n "$APT" ]; then
                pull_apt && return 0
                if [ "$(id -u)" -eq 0 ]; then
                    # shellcheck disable=SC2086
                    apt-get install -y $APT && return 0
                elif command -v sudo >/dev/null 2>&1 && sudo -n true >/dev/null 2>&1; then
                    # shellcheck disable=SC2086
                    sudo apt-get install -y $APT && return 0
                fi
            fi
            ;;
        dnf)
            if [ -n "$DNF" ]; then
                pull_dnf && return 0
                if [ "$(id -u)" -eq 0 ]; then
                    # shellcheck disable=SC2086
                    dnf install -y $DNF && return 0
                elif command -v sudo >/dev/null 2>&1 && sudo -n true >/dev/null 2>&1; then
                    # shellcheck disable=SC2086
                    sudo dnf install -y $DNF && return 0
                fi
            fi
            ;;
        pacman)
            if [ -n "$PACMAN" ]; then
                if [ "$(id -u)" -eq 0 ]; then
                    # shellcheck disable=SC2086
                    pacman -S --needed --noconfirm $PACMAN && return 0
                elif command -v sudo >/dev/null 2>&1 && sudo -n true >/dev/null 2>&1; then
                    # shellcheck disable=SC2086
                    sudo pacman -S --needed --noconfirm $PACMAN && return 0
                fi
            fi
            ;;
        zypper)
            if [ -n "$ZYPPER" ]; then
                if [ "$(id -u)" -eq 0 ]; then
                    # shellcheck disable=SC2086
                    zypper install -y $ZYPPER && return 0
                elif command -v sudo >/dev/null 2>&1 && sudo -n true >/dev/null 2>&1; then
                    # shellcheck disable=SC2086
                    sudo zypper install -y $ZYPPER && return 0
                fi
            fi
            ;;
        apk)
            if [ -n "$APK" ]; then
                if [ "$(id -u)" -eq 0 ]; then
                    # shellcheck disable=SC2086
                    apk add $APK && return 0
                elif command -v sudo >/dev/null 2>&1 && sudo -n true >/dev/null 2>&1; then
                    # shellcheck disable=SC2086
                    sudo apk add $APK && return 0
                fi
            fi
            ;;
        brew)
            if [ -n "$BREW" ]; then
                # shellcheck disable=SC2086
                brew install $BREW && return 0
            fi
            ;;
        winget)
            if [ -n "$WINGET" ]; then
                # shellcheck disable=SC2086
                winget install -e --id $WINGET && return 0
            fi
            ;;
        choco)
            if [ -n "$CHOCO" ]; then
                # shellcheck disable=SC2086
                choco install -y $CHOCO && return 0
            fi
            ;;
        scoop)
            if [ -n "$SCOOP" ]; then
                # shellcheck disable=SC2086
                scoop install $SCOOP && return 0
            fi
            ;;
    esac
    return 1
}

need_tool() {
    command -v "$1" >/dev/null 2>&1 && return 0
    install_pkgs || true
    command -v "$1" >/dev/null 2>&1
}

install_llama() {
    need_tool cmake || true
    need_tool cc || need_tool gcc || true
    need_tool git || true
    LLAMA=${LLAMA:-/tmp/llama.cpp}
    if [ ! -d "$LLAMA/.git" ] && [ ! -f "$LLAMA/CMakeLists.txt" ]; then
        git clone --depth 1 https://github.com/ggerganov/llama.cpp "$LLAMA"
    fi
    if [ ! -f "$LLAMA/build/bin/libllama.so" ] && [ ! -f "$LLAMA/build/bin/libllama.dylib" ] && [ ! -f "$LLAMA/build/bin/llama.dll" ] && [ ! -f "$LLAMA/build/Release/llama.dll" ]; then
        cmake -S "$LLAMA" -B "$LLAMA/build" -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=ON \
            -DLLAMA_BUILD_TESTS=OFF -DLLAMA_BUILD_EXAMPLES=OFF -DLLAMA_BUILD_SERVER=OFF -DLLAMA_BUILD_TOOLS=OFF
        cmake --build "$LLAMA/build" -j"$(jobs)" --target llama ggml
    fi
    for dir in "$LLAMA/build/bin" "$LLAMA/build/lib" "$LLAMA/build/Release" "$LLAMA/build"; do
        [ -d "$dir" ] || continue
        cp -a "$dir"/libllama* "$dir"/libggml* "$dir"/llama.dll "$dir"/ggml*.dll "$ROOT/native/" 2>/dev/null || true
    done
    INC="-I$LLAMA/include -I$LLAMA/ggml/include"
    LIBDIR="$ROOT/native"
    if [ "$OS" = macos ]; then
        cc -dynamiclib -fPIC -O2 "$ROOT/native/abi.c" $INC -L"$LIBDIR" -lllama \
            -install_name libllamaura.dylib -o "$ROOT/native/libllamaura.dylib"
    elif [ "$OS" = windows ]; then
        cc -shared -O2 "$ROOT/native/abi.c" $INC -L"$LIBDIR" -lllama -o "$ROOT/native/llamaura.dll"
    else
        cc -shared -fPIC -O2 "$ROOT/native/abi.c" $INC -L"$LIBDIR" -lllama \
            -Wl,-soname,libllamaura.so -Wl,-rpath,"$LIBDIR" -o "$ROOT/native/libllamaura.so"
    fi
}

install_llvm() {
    install_pkgs || true
    if has_all; then
        return 0
    fi
    for config in $(command -v llvm-config 2>/dev/null) /usr/bin/llvm-config-* \
        /usr/lib/llvm-*/bin/llvm-config /usr/local/opt/llvm*/bin/llvm-config \
        /opt/homebrew/opt/llvm*/bin/llvm-config; do
        [ -x "$config" ] || continue
        dir=$("$config" --libdir 2>/dev/null) || continue
        [ -d "$dir" ] || continue
        cp -a "$dir"/libLLVM* "$ROOT/native/" 2>/dev/null || true
    done
}

pkg_names() {
    manager=$(pkg_manager)
    case "$manager" in
        apt-get) echo "$APT" ;;
        dnf) echo "$DNF" ;;
        pacman) echo "$PACMAN" ;;
        zypper) echo "$ZYPPER" ;;
        apk) echo "$APK" ;;
        brew) echo "$BREW" ;;
        winget) echo "$WINGET" ;;
        choco) echo "$CHOCO" ;;
        scoop) echo "$SCOOP" ;;
    esac
}

say_missing() {
    for name in $HAS; do
        found=$(find_lib "$name" || true)
        if [ -z "$found" ]; then
            echo "missing C library: lib${name}"
        fi
    done
}

if [ "$CHECK" = 1 ]; then
    echo "Ura package ${NAME:-native}"
    echo "folder $ROOT"
    echo "os $OS  arch $ARCH"
    for name in $HAS; do
        found=$(find_lib "$name" || true)
        if [ -n "$found" ]; then
            echo "C library lib${name}: $found"
        else
            echo "C library lib${name}: missing"
        fi
    done
    exit 0
fi

echo "Ura package ${NAME:-native} is already installed in:"
echo "$ROOT"
echo "make installs the C library. ura install installs Ura packages."

if [ "$INSTALL" = llama ]; then
    if ! has_all; then
        say_missing
        echo "building libllama and libllamaura"
        install_llama
    fi
elif [ "$INSTALL" = llvm ]; then
    if ! has_all; then
        say_missing
        echo "looking for libLLVM"
        install_llvm
    fi
else
    if ! has_all; then
        say_missing
        names=$(pkg_names)
        if [ -n "$names" ]; then
            echo "installing the C library with packages: $names"
            if ! install_pkgs; then
                echo "the package manager could not install the C library"
            fi
        else
            echo "this Makefile has no package name that can download lib${HAS%% *} on $OS"
            echo "install that C library on this computer, then run make again"
        fi
    fi
fi

copy_found
if has_all; then
    echo "C library ready in $ROOT/native"
    echo "URA_LIBC=$ROOT/native"
    exit 0
fi

echo "the C library is still missing"
say_missing
echo "install the C library, then copy this command, paste it, and press Enter:"
echo "make -C $ROOT"
exit 1
