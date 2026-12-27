#!/bin/bash
# Universal Ki-Kernel Build Script for SM8250 (munch / alioth / etc.)
# Supports: AOSP / Custom ROM, MIUI / HyperOS, & ColorOS / OxygenOS
# Usage: bash build.sh <target_device> [variant] [target_os]
#   variant   : ksu (default) | nosusfs | noksu
#   target_os : aosp (default) | miui | coloros | both

set -e

TARGET_DEVICE=$1
KERNEL_NAME="Ki-kernel"
KERNEL_VERSION="v1.7"
BUILD_DATETIME=$(date +'%Y%m%d_%H%M')
GIT_HASH=$(git rev-parse --short HEAD 2>/dev/null || echo "nogit")
git diff --quiet --ignore-submodules HEAD 2>/dev/null || GIT_HASH="${GIT_HASH}-dirty"

if [ -z "$1" ]; then
    echo "=========================================================="
    echo "  Ki-Kernel Build Script ($KERNEL_VERSION)"
    echo "=========================================================="
    echo "Usage: bash build.sh <target_device> [variant] [target_os]"
    echo ""
    echo "Arguments:"
    echo "  target_device : munch, alioth, apollo, lmi, umi, etc."
    echo "  variant       : ksu (default) | nosusfs | noksu"
    echo "  target_os     : aosp (default) | miui | coloros (or oplus/oos) | both"
    echo ""
    echo "Examples:"
    echo "  bash build.sh munch ksu aosp     # Build AOSP with ReSukiSU + SuSFS"
    echo "  bash build.sh munch ksu miui     # Build MIUI/HyperOS with ReSukiSU + SuSFS"
    echo "  bash build.sh munch ksu coloros  # Build ColorOS/OxygenOS/RealmeUI with ReSukiSU + SuSFS"
    echo "  bash build.sh munch ksu both     # Build Universal Dual-OS zip"
    echo "=========================================================="
    exit 1
fi

# Detect Toolchain (Neutron Clang 24 > ZyCromerZ Clang 16 > Proton)
NEUTRON_PATH=$HOME/neutron-clang/bin
ZYC_PATH=$HOME/zyc-clang/bin
PROTON_PATH=$HOME/proton-clang/proton-clang-20210522/bin

USE_LLVM_IAS=0
if [ -d "$NEUTRON_PATH" ]; then
    export PATH="$NEUTRON_PATH:$PATH"
    USE_LLVM_IAS=1
    echo "Using Toolchain: Neutron Clang ($NEUTRON_PATH)"
elif [ -d "$ZYC_PATH" ]; then
    export PATH="$ZYC_PATH:$PATH"
    echo "Using Toolchain: ZyCromerZ Clang 16 ($ZYC_PATH)"
elif [ -d "$PROTON_PATH" ]; then
    export PATH="$PROTON_PATH:$PATH"
    echo "Using Toolchain: Proton Clang ($PROTON_PATH)"
else
    echo "Error: No suitable Clang toolchain found."
    exit 1
fi

if ! command -v ld.lld >/dev/null 2>&1 && ! command -v aarch64-linux-gnu-ld >/dev/null 2>&1; then
    echo "[ld.lld / aarch64-linux-gnu-ld] not found in environment."
    exit 1
fi

if ! command -v clang >/dev/null 2>&1; then
    echo "[clang] not found in environment."
    exit 1
fi

# Enable ccache for fast compiling
export CCACHE_DIR="$HOME/.cache/ccache_mikernel"
mkdir -p "$HOME/.ccache-bin"
CCACHE_BIN="$(command -v ccache || echo "$HOME/.local/bin/ccache")"
if [ -x "$CCACHE_BIN" ]; then
    ln -sf "$CCACHE_BIN" "$HOME/.ccache-bin/clang"
    ln -sf "$CCACHE_BIN" "$HOME/.ccache-bin/clang++"
    ln -sf "$CCACHE_BIN" "$HOME/.ccache-bin/gcc"
    ln -sf "$CCACHE_BIN" "$HOME/.ccache-bin/g++"
    export PATH="$HOME/.ccache-bin:/usr/lib/ccache/bin:/usr/lib/ccache:$PATH"
    "$CCACHE_BIN" -M 30G >/dev/null 2>&1 || true
    echo "Using ccache: $($CCACHE_BIN --version | head -n 1)"
else
    export PATH="/usr/lib/ccache/bin:/usr/lib/ccache:$PATH"
fi
export CC="ccache gcc"
export CXX="ccache g++"
echo "CCACHE_DIR: [$CCACHE_DIR]"

export KBUILD_BUILD_USER="build-user"
export KBUILD_BUILD_HOST="build-host"

MAKE_ARGS="ARCH=arm64 SUBARCH=arm64 O=out CC=clang LD=ld.lld AR=llvm-ar NM=llvm-nm OBJCOPY=llvm-objcopy OBJDUMP=llvm-objdump READELF=llvm-readelf STRIP=llvm-strip HOSTCC=$PWD/tools/hostcc HOSTLD=/usr/bin/ld.bfd CROSS_COMPILE=aarch64-linux-gnu- CROSS_COMPILE_ARM32=arm-linux-gnueabi- CROSS_COMPILE_COMPAT=arm-linux-gnueabi- CLANG_TRIPLE=aarch64-linux-gnu-"
if [ "$USE_LLVM_IAS" -eq 1 ]; then
    MAKE_ARGS="$MAKE_ARGS LLVM=1 LLVM_IAS=1"
fi

if [ ! -f "arch/arm64/configs/${TARGET_DEVICE}_defconfig" ]; then
    echo "Error: arch/arm64/configs/${TARGET_DEVICE}_defconfig not found."
    exit 1
fi

echo "[clang --version]:"
clang --version

# Parse Variant (Root / SuSFS)
KSU_ENABLE=1
SUSFS_ENABLE=1
VARIANT_TAG="KSU+SUSFS"

case "$2" in
    ksu|ksu-susfs|susfs|"")
        KSU_ENABLE=1
        SUSFS_ENABLE=1
        VARIANT_TAG="KSU+SUSFS"
        ;;
    ksu-nosusfs|nosusfs|plain|onlyksu|ksu-only|only-ksu)
        KSU_ENABLE=1
        SUSFS_ENABLE=0
        VARIANT_TAG="KSU"
        ;;
    noksu|vanilla|none|no-ksu)
        KSU_ENABLE=0
        SUSFS_ENABLE=0
        VARIANT_TAG="NOKSU"
        ;;
    *)
        echo "Unknown variant: $2. Defaulting to KSU+SUSFS."
        KSU_ENABLE=1
        SUSFS_ENABLE=1
        VARIANT_TAG="KSU+SUSFS"
        ;;
esac

# Parse Target OS (aosp, miui, coloros, both)
TARGET_OS="${3:-aosp}"
case "$TARGET_OS" in
    aosp|miui|both|all) ;;
    coloros|oplus|oos|realme) TARGET_OS="coloros" ;;
    *) TARGET_OS="aosp" ;;
esac

echo "=========================================================="
echo "Target Device : $TARGET_DEVICE"
echo "Kernel        : $KERNEL_NAME $KERNEL_VERSION"
echo "Variant       : $VARIANT_TAG"
echo "Target OS     : $TARGET_OS"
echo "=========================================================="

apply_ksu_config() {
    if [ $KSU_ENABLE -eq 1 ]; then
        scripts/config --file out/.config \
            -e KSU \
            -e THREAD_INFO_IN_TASK \
            -d KSU_KPROBES_HOOK \
            -d KSU_DEBUG \
            -d KSU_TRACEPOINT_HOOK \
            -e KSU_THRONE_TRACKER_ALWAYS_THREADED \
            -d KSU_ALLOWLIST_WORKAROUND \
            -e KSU_LSM_SECURITY_HOOKS \
            -d KSU_MANUAL_HOOK \
            -e KSU_MULTI_MANAGER_SUPPORT

        if [ $SUSFS_ENABLE -eq 1 ]; then
            scripts/config --file out/.config \
                -e KSU_SUSFS \
                -d KSU_MANUAL_HOOK \
                -d KSU_TRACEPOINT_HOOK \
                -e KSU_SUSFS_SUS_PATH \
                -e KSU_SUSFS_SUS_MAP \
                -e KSU_SUSFS_SUS_NETLINK \
                -e KSU_SUSFS_AUTO_ADD_SUS_KSURULES \
                -e KSU_SUSFS_AUTO_ADD_SUS_BIND_MOUNT \
                -e KSU_SUSFS_SUS_SU \
                -e KSU_SUSFS_SUS_MOUNT \
                -e KSU_SUSFS_SUS_KSTAT \
                -d KSU_SUSFS_SPOOF_UNAME \
                -e KSU_SUSFS_ENABLE_LOG \
                -e KSU_SUSFS_HIDE_KSU_SUSFS_SYMBOLS \
                -e KSU_SUSFS_SPOOF_CMDLINE_OR_BOOTCONFIG \
                -e KSU_SUSFS_OPEN_REDIRECT \
                -e KSU_SUSFS_SUS_OVERLAYFS \
                -e KSU_SUSFS_ENABLE_AVC_LOG_SPOOFING \
                -e KSU_SUSFS_PRIORITY_UID_FILTER
        else
            scripts/config --file out/.config \
                -e KSU_MANUAL_HOOK \
                -d KSU_MANUAL_HOOK_AUTO_INITRC_HOOK \
                -d KSU_TRACEPOINT_HOOK \
                -d KSU_SUSFS \
                -d KSU_SUSFS_SUS_PATH \
                -d KSU_SUSFS_SUS_MAP \
                -d KSU_SUSFS_SUS_NETLINK \
                -d KSU_SUSFS_AUTO_ADD_SUS_KSURULES \
                -d KSU_SUSFS_AUTO_ADD_SUS_BIND_MOUNT \
                -d KSU_SUSFS_SUS_SU \
                -d KSU_SUSFS_SUS_MOUNT \
                -d KSU_SUSFS_SUS_KSTAT \
                -d KSU_SUSFS_SPOOF_UNAME \
                -d KSU_SUSFS_ENABLE_LOG \
                -d KSU_SUSFS_HIDE_KSU_SUSFS_SYMBOLS \
                -d KSU_SUSFS_SPOOF_CMDLINE_OR_BOOTCONFIG \
                -d KSU_SUSFS_OPEN_REDIRECT \
                -d KSU_SUSFS_SUS_OVERLAYFS \
                -d KSU_SUSFS_ENABLE_AVC_LOG_SPOOFING \
                -d KSU_SUSFS_PRIORITY_UID_FILTER
        fi
    else
        scripts/config --file out/.config \
            -d KSU \
            -d KSU_MANUAL_HOOK \
            -d KSU_TRACEPOINT_HOOK \
            -d KSU_SUSFS \
            -d KSU_SUSFS_SUS_PATH \
            -d KSU_SUSFS_SUS_MAP \
            -d KSU_SUSFS_SUS_NETLINK \
            -d KSU_SUSFS_AUTO_ADD_SUS_KSURULES \
            -d KSU_SUSFS_AUTO_ADD_SUS_BIND_MOUNT \
            -d KSU_SUSFS_SUS_SU \
            -d KSU_SUSFS_SUS_MOUNT \
            -d KSU_SUSFS_SUS_KSTAT \
            -d KSU_SUSFS_SPOOF_UNAME \
            -d KSU_SUSFS_ENABLE_LOG \
            -d KSU_SUSFS_HIDE_KSU_SUSFS_SYMBOLS \
            -d KSU_SUSFS_SPOOF_CMDLINE_OR_BOOTCONFIG \
            -d KSU_SUSFS_OPEN_REDIRECT \
            -d KSU_SUSFS_SUS_OVERLAYFS \
            -d KSU_SUSFS_ENABLE_AVC_LOG_SPOOFING \
            -d KSU_SUSFS_PRIORITY_UID_FILTER
    fi
}

apply_droidspaces_config() {
    local config_file="${1:-out/.config}"

    echo "Enforcing Droidspaces & Containerization configs..."
    scripts/config --file "$config_file" \
        -e SYSCTL \
        -e SYSVIPC \
        -e POSIX_MQUEUE \
        -e NAMESPACES \
        -e PID_NS \
        -e UTS_NS \
        -e IPC_NS \
        -e USER_NS \
        -e SECCOMP \
        -e SECCOMP_FILTER \
        -e CGROUPS \
        -e CGROUP_DEVICE \
        -e CGROUP_SCHED \
        -e FAIR_GROUP_SCHED \
        -e CGROUP_FREEZER \
        -e CGROUP_NET_PRIO \
        -e MEMCG \
        -e MEMCG_SWAP \
        -e MEMCG_SWAP_ENABLED \
        -e CFS_BANDWIDTH \
        -e CGROUP_PIDS \
        -e CGROUP_CPUACCT \
        -e DEVTMPFS \
        -e OVERLAY_FS \
        -e TMPFS_POSIX_ACL \
        -e TMPFS_XATTR \
        -e FW_LOADER \
        -e FW_LOADER_USER_HELPER \
        -e NET_NS \
        -e VETH \
        -e MACVLAN \
        -e MACVTAP \
        -e IPVLAN \
        -e IPVTAP \
        -e BRIDGE \
        -e NETFILTER \
        -e BRIDGE_NETFILTER \
        -e NETFILTER_ADVANCED \
        -e NF_CONNTRACK \
        -e IP_NF_IPTABLES \
        -e IP_NF_FILTER \
        -e NF_NAT \
        -e NF_TABLES \
        -e IP_NF_TARGET_MASQUERADE \
        -e NETFILTER_XT_TARGET_TCPMSS \
        -e NETFILTER_XT_MATCH_ADDRTYPE \
        -e NF_CT_NETLINK \
        -e NF_NAT_REDIRECT \
        -e IP_ADVANCED_ROUTER \
        -e IP_MULTIPLE_TABLES \
        -e NF_NAT_IPV4 \
        -e IP_NF_NAT \
        -e IPV6 \
        -e IPV6_MULTIPLE_TABLES \
        -e IP6_NF_IPTABLES \
        -e IP6_NF_FILTER \
        -e IP6_NF_MANGLE \
        -e IP6_NF_NAT \
        -e IP6_NF_TARGET_MASQUERADE \
        -e NF_NAT_IPV6 \
        -e NETFILTER_XT_MATCH_COMMENT \
        -e NETFILTER_XT_MATCH_STATE \
        -e NETFILTER_XT_MATCH_CONNTRACK \
        -e NETFILTER_XT_MATCH_MULTIPORT \
        -e NETFILTER_XT_MATCH_HL \
        -e IP_NF_TARGET_REJECT \
        -e IP6_NF_TARGET_REJECT \
        -e NETFILTER_XT_TARGET_LOG \
        -e NETFILTER_XT_MATCH_RECENT \
        -e NETFILTER_XT_MATCH_LIMIT \
        -e NETFILTER_XT_MATCH_HASHLIMIT \
        -e NETFILTER_XT_MATCH_OWNER \
        -e NETFILTER_XT_MATCH_PKTTYPE \
        -e NETFILTER_XT_MATCH_MARK \
        -e NETFILTER_XT_TARGET_MARK \
        -e IP_SET \
        -e IP_SET_HASH_IP \
        -e IP_SET_HASH_NET \
        -e NETFILTER_XT_SET \
        -e NETFILTER_NETLINK_QUEUE \
        -e NETFILTER_NETLINK_LOG \
        -e NETFILTER_XT_TARGET_NFLOG \
        -e NETFILTER_XT_TARGET_CHECKSUM \
        -e USB_CONFIGFS_RNDIS \
        -e USB_CONFIGFS_ECM \
        --set-val BLK_DEV_LOOP_MIN_COUNT 32
}

echo "Cleaning build directories..."
rm -rf out/ anykernel/
rm -rf include/config include/generated arch/*/include/generated .config 2>/dev/null || true
rm -rf build_artifacts 2>/dev/null || true
mkdir -p build_artifacts/aosp build_artifacts/miui

echo "Setting up AnyKernel3..."
if [ -d "../AnyKernel3" ]; then
    echo "Using local AnyKernel3 (../AnyKernel3)..."
    rm -rf anykernel/
    cp -r ../AnyKernel3 anykernel
    rm -f anykernel/MUNCH-* anykernel/*.zip 2>/dev/null || true
else
    git clone https://github.com/kvsnr113/AnyKernel3 -b master --single-branch --depth=1 anykernel || \
    git clone https://github.com/osm0sis/AnyKernel3 -b master --single-branch --depth=1 anykernel
fi

local_version_date_str="-${KERNEL_NAME}-${KERNEL_VERSION}"

GPU_DTSI="arch/arm64/boot/dts/vendor/qcom/kona-v2-gpu.dtsi"
GPU_DTSI_BAK=$(mktemp /tmp/kona-v2-gpu.XXXXXX.dtsi)
cp -f "$GPU_DTSI" "$GPU_DTSI_BAK"
cleanup_dtsi() {
    if [ -f "$GPU_DTSI_BAK" ]; then
        cp -f "$GPU_DTSI_BAK" "$GPU_DTSI" 2>/dev/null || true
        rm -f "$GPU_DTSI_BAK"
    fi
}
trap cleanup_dtsi EXIT

# Pre-generate SELinux headers so KernelSU never races with parallel make
if [ ! -f "security/selinux/flask.h" ]; then
    echo "Pre-generating SELinux flask.h..."
    gcc -Iinclude/uapi -Iinclude -Isecurity/selinux/include scripts/selinux/genheaders/genheaders.c -o /tmp/genheaders
    /tmp/genheaders security/selinux/flask.h security/selinux/av_permissions.h
fi

# ------------------------------------------------------------
# BUILD AOSP
# ------------------------------------------------------------
if [ "$TARGET_OS" == "aosp" ] || [ "$TARGET_OS" == "both" ] || [ "$TARGET_OS" == "all" ]; then
    echo ""
    echo ">>> Compiling Kernel for AOSP / Custom ROM <<<"
    rm -rf out/
    make $MAKE_ARGS ${TARGET_DEVICE}_defconfig
    scripts/config --file out/.config --set-str LOCALVERSION "${local_version_date_str}"
    scripts/config --file out/.config -d IKHEADERS
    apply_ksu_config
    apply_droidspaces_config
    make $MAKE_ARGS olddefconfig
    bash scripts/check-droidspaces-config.sh out/.config
    # KernelSU compiles against out/usr/include, so install it before the parallel make
    make $MAKE_ARGS headers_install -j$(nproc)
    make $MAKE_ARGS KCFLAGS="-O2" -j$(nproc)

    if [ ! -f "out/arch/arm64/boot/Image" ]; then
        echo "Error: AOSP Image compilation failed."
        exit 1
    fi

    echo "Compiling DTBs (Extreme UV + OC 683 MHz)..."
    cp -f arch/arm64/boot/dts/gpu_profiles/kona-v2-gpu-extreme.dtsi arch/arm64/boot/dts/vendor/qcom/kona-v2-gpu.dtsi
    rm -rf out/arch/arm64/boot/dts
    make $MAKE_ARGS dtbs -j$(nproc)
    if [ -f "out/arch/arm64/boot/dts/vendor/qcom/kona-v2.1.dtb" ]; then
        cp out/arch/arm64/boot/dts/vendor/qcom/kona-v2.1.dtb build_artifacts/aosp/dtb_oc
    else
        find out/arch/arm64/boot/dts -name '*.dtb' | sort | head -n 1 | xargs cat > build_artifacts/aosp/dtb_oc
    fi

    echo "Compiling DTBs (Stock 670 MHz + Safe Voltage)..."
    cp -f arch/arm64/boot/dts/gpu_profiles/kona-v2-gpu-stock.dtsi arch/arm64/boot/dts/vendor/qcom/kona-v2-gpu.dtsi
    rm -rf out/arch/arm64/boot/dts
    make $MAKE_ARGS dtbs -j$(nproc)
    if [ -f "out/arch/arm64/boot/dts/vendor/qcom/kona-v2.1.dtb" ]; then
        cp out/arch/arm64/boot/dts/vendor/qcom/kona-v2.1.dtb build_artifacts/aosp/dtb_stock
    else
        find out/arch/arm64/boot/dts -name '*.dtb' | sort | head -n 1 | xargs cat > build_artifacts/aosp/dtb_stock
    fi
    cp build_artifacts/aosp/dtb_stock build_artifacts/aosp/dtb
    cp -f "$GPU_DTSI_BAK" "$GPU_DTSI"

    cp out/arch/arm64/boot/Image build_artifacts/aosp/Image
    echo ">>> AOSP Build Done! <<<"
fi

# ------------------------------------------------------------
# BUILD MIUI / HyperOS
# ------------------------------------------------------------
if [ "$TARGET_OS" == "miui" ] || [ "$TARGET_OS" == "coloros" ] || [ "$TARGET_OS" == "both" ] || [ "$TARGET_OS" == "all" ]; then
    echo ""
    if [ "$TARGET_OS" == "coloros" ]; then
        echo ">>> Compiling Kernel for ColorOS / OxygenOS / RealmeUI <<<"
    else
        echo ">>> Compiling Kernel for MIUI / HyperOS <<<"
    fi
    rm -rf out/
    rm -rf include/config include/generated arch/*/include/generated .config 2>/dev/null || true
    make $MAKE_ARGS ${TARGET_DEVICE}_defconfig
    scripts/config --file out/.config --set-str LOCALVERSION "${local_version_date_str}"
    scripts/config --file out/.config -d IKHEADERS
    apply_ksu_config
    apply_droidspaces_config

    # Enable MIUI hardware drivers, disable obsolete/hanging daemons
    scripts/config --file out/.config \
        -e EROFS_FS \
        -e EROFS_FS_XATTR \
        -e EROFS_FS_POSIX_ACL \
        -e EROFS_FS_SECURITY \
        -e EROFS_FS_ZIP \
        -e EROFS_FS_PCPU_KTHREAD \
        -e EROFS_FS_PCPU_KTHREAD_HIPRI \
        -d PSTORE_COMPRESS \
        --set-str STATIC_USERMODEHELPER_PATH "" \
        -d SF_BINDER \
        -d MILLET \
        -d MIGT \
        -d MIGT_ENERGY_MODEL \
        -d BOOTUP_RECLAIM \
        -d MI_RECLAIM \
        -d RTMM \
        -e XIAOMI_MIUI \
        -e TECHPACK_CAMERA_XIAOMI \
        -e OVERLAY_FS \
        -d DEBUG_FS \
        -e LTO_NONE \
        -d LTO_CLANG \
        -d LOCALVERSION_AUTO \
        -e MODULE_FORCE_LOAD \
        -d MODVERSIONS \
        -d MODULE_SIG \
        -d MODULE_SIG_ALL \
        -d MODULE_SIG_SHA512 \
        -d MODULE_SIG_HASH \
        -e CPU_FREQ_DEFAULT_GOV_SCHEDUTIL \
        -d CPU_FREQ_DEFAULT_GOV_PERFORMANCE \
        -d CORESIGHT \
        -d IPC_LOGGING \
        -d SCHEDSTATS \
        -d DEBUG_INFO \
        -d IKHEADERS

    make $MAKE_ARGS olddefconfig
    bash scripts/check-droidspaces-config.sh out/.config
    # KernelSU compiles against out/usr/include, so install it before the parallel make
    make $MAKE_ARGS headers_install -j$(nproc)
    make $MAKE_ARGS KCFLAGS="-O2" -j$(nproc)

    if [ ! -f "out/arch/arm64/boot/Image" ]; then
        echo "Error: Image compilation failed."
        exit 1
    fi

    echo "Compiling DTBs (Extreme UV + OC 683 MHz)..."
    cp -f arch/arm64/boot/dts/gpu_profiles/kona-v2-gpu-extreme.dtsi arch/arm64/boot/dts/vendor/qcom/kona-v2-gpu.dtsi
    rm -rf out/arch/arm64/boot/dts
    make $MAKE_ARGS dtbs -j$(nproc)
    if [ -f "out/arch/arm64/boot/dts/vendor/qcom/kona-v2.1.dtb" ]; then
        cp out/arch/arm64/boot/dts/vendor/qcom/kona-v2.1.dtb build_artifacts/miui/dtb_oc
    else
        find out/arch/arm64/boot/dts -name '*.dtb' | sort | head -n 1 | xargs cat > build_artifacts/miui/dtb_oc
    fi

    echo "Compiling DTBs (Stock 670 MHz + Safe Voltage)..."
    cp -f arch/arm64/boot/dts/gpu_profiles/kona-v2-gpu-stock.dtsi arch/arm64/boot/dts/vendor/qcom/kona-v2-gpu.dtsi
    rm -rf out/arch/arm64/boot/dts
    make $MAKE_ARGS dtbs -j$(nproc)
    if [ -f "out/arch/arm64/boot/dts/vendor/qcom/kona-v2.1.dtb" ]; then
        cp out/arch/arm64/boot/dts/vendor/qcom/kona-v2.1.dtb build_artifacts/miui/dtb_stock
    else
        find out/arch/arm64/boot/dts -name '*.dtb' | sort | head -n 1 | xargs cat > build_artifacts/miui/dtb_stock
    fi
    cp build_artifacts/miui/dtb_stock build_artifacts/miui/dtb
    cp -f "$GPU_DTSI_BAK" "$GPU_DTSI"

    cp out/arch/arm64/boot/Image build_artifacts/miui/Image
    if [ "$TARGET_OS" == "coloros" ]; then
        echo ">>> ColorOS / OxygenOS Build Done! <<<"
    else
        echo ">>> MIUI / HyperOS Build Done! <<<"
    fi
fi

# ------------------------------------------------------------
# PACKAGING ANYKERNEL3
# ------------------------------------------------------------
echo ""
echo ">>> Packaging AnyKernel3 Flashable Zip <<<"
rm -rf anykernel/kernels/ anykernel/dtbs/ anykernel/Image anykernel/Image.xz anykernel/dtb anykernel/dtb_oc anykernel/dtb_stock anykernel/dtbo.img 2>/dev/null

stage_kernel_image() {
    local src="$1" dst="$2"
    if command -v xz >/dev/null 2>&1; then
        xz -6 --check=crc32 -T0 -c "$src" > "${dst}.xz"
    else
        cp "$src" "$dst"
    fi
}

if [ "$TARGET_OS" == "aosp" ]; then
    mkdir -p anykernel/kernels/aosp/
    stage_kernel_image build_artifacts/aosp/Image anykernel/kernels/aosp/Image
    cp build_artifacts/aosp/dtb_oc anykernel/dtb_oc
    cp build_artifacts/aosp/dtb_stock anykernel/dtb_stock
elif [ "$TARGET_OS" == "miui" ]; then
    mkdir -p anykernel/kernels/miui/
    stage_kernel_image build_artifacts/miui/Image anykernel/kernels/miui/Image
    cp build_artifacts/miui/dtb_oc anykernel/dtb_oc
    cp build_artifacts/miui/dtb_stock anykernel/dtb_stock
elif [ "$TARGET_OS" == "coloros" ]; then
    mkdir -p anykernel/kernels/coloros/
    stage_kernel_image build_artifacts/miui/Image anykernel/kernels/coloros/Image
    cp build_artifacts/miui/dtb_oc anykernel/dtb_oc
    cp build_artifacts/miui/dtb_stock anykernel/dtb_stock
else
    mkdir -p anykernel/kernels/aosp/ anykernel/kernels/miui/
    stage_kernel_image build_artifacts/aosp/Image anykernel/kernels/aosp/Image
    stage_kernel_image build_artifacts/miui/Image anykernel/kernels/miui/Image
    cp build_artifacts/miui/dtb_oc anykernel/dtb_oc
    cp build_artifacts/miui/dtb_stock anykernel/dtb_stock
fi

# DO NOT include dtbo (preserve panel/touch drivers from ROM)
rm -f anykernel/dtbo.img anykernel/kernels/dtbo.img anykernel/kernels/*/*.img 2>/dev/null
cp -f anykernel_template/anykernel.sh anykernel/anykernel.sh
sed -i "s/| munch /| ${TARGET_DEVICE} /g; s/^KI_TARGET=.*/KI_TARGET=${TARGET_DEVICE};/" anykernel/anykernel.sh
[ -d anykernel_template/tools ] && cp -rf anykernel_template/tools/* anykernel/tools/ 2>/dev/null || true

cd anykernel

if [ "$TARGET_OS" == "aosp" ]; then
    ZIP_FILENAME="${VARIANT_TAG}_Ki-kernel-AOSP-${KERNEL_VERSION}_${TARGET_DEVICE}_${BUILD_DATETIME}_${GIT_HASH}.zip"
elif [ "$TARGET_OS" == "miui" ]; then
    ZIP_FILENAME="${VARIANT_TAG}_Ki-kernel-MIUI-${KERNEL_VERSION}_${TARGET_DEVICE}_${BUILD_DATETIME}_${GIT_HASH}.zip"
elif [ "$TARGET_OS" == "coloros" ]; then
    ZIP_FILENAME="${VARIANT_TAG}_Ki-kernel-ColorOS-${KERNEL_VERSION}_${TARGET_DEVICE}_${BUILD_DATETIME}_${GIT_HASH}.zip"
else
    ZIP_FILENAME="${VARIANT_TAG}_Ki-kernel-Universal-${KERNEL_VERSION}_${TARGET_DEVICE}_${BUILD_DATETIME}_${GIT_HASH}.zip"
fi

zip -r9 -n .xz "$ZIP_FILENAME" ./* -x .git .gitignore out/ ./*.zip
mkdir -p ../release
cp -f "$ZIP_FILENAME" ../release/
mkdir -p ../../release 2>/dev/null || true
cp -f "$ZIP_FILENAME" ../../release/ 2>/dev/null || true
cp -f "$ZIP_FILENAME" /home/kiki/Unduhan/ 2>/dev/null || true
cp -f "$ZIP_FILENAME" /home/kiki/Downloads/ 2>/dev/null || true
mv "$ZIP_FILENAME" ../
cd ..

rm -rf build_artifacts 2>/dev/null || true

echo "=========================================================="
echo "Build Finished Successfully!"
echo "Flashable Zip: [./$ZIP_FILENAME]"
echo "=========================================================="
