### AnyKernel3 Ramdisk Mod Script
## osm0sis @ xda-developers
## Ki-kernel AOSP for SM8250 (munch)

### AnyKernel setup
properties() { '
kernel.string=Ki-kernel
do.devicecheck=1
do.modules=0
do.systemless=1
do.cleanup=1
do.cleanuponabort=0
device.name1=munch
device.name2=munchin
device.name3=alioth
device.name4=aliothin
device.name5=apollo
device.name6=apolloin
device.name7=lmi
device.name8=ossi
device.name9=OP515BL1
device.name10=OnePlus8T
device.name11=lemonades
supported.versions=
supported.patchlevels=
supported.vendorpatchlevels=
'; } # end properties

### AnyKernel install
BLOCK=/dev/block/bootdevice/by-name/boot;
block=/dev/block/bootdevice/by-name/boot;
IS_SLOT_DEVICE=auto;
is_slot_device=auto;
RAMDISK_COMPRESSION=auto;
ramdisk_compression=auto;
PATCH_VBMETA_FLAG=auto;
patch_vbmeta_flag=auto;
NO_BLOCK_DISPLAY=1;
no_block_display=1;

. tools/ak3-core.sh;

# Setup home directory for AnyKernel3
AKHOME="${AKHOME:-${home:-$PWD}}";
home="$AKHOME";

ui_print " ";
ui_print "  ===========================================";
ui_print "  |          Ki-Kernel v1.7 | munch         |";
ui_print "  |                                         |";
ui_print "  ===========================================";
ui_print " ";

# Refuse to flash when the ROM/recovery reports a different SM8250 device.
# Unknown names (ported ROMs) are allowed through.
KI_TARGET=munch;
KI_PROPS=" $(getprop ro.product.device) $(getprop ro.build.product) $(getprop ro.product.vendor.device) $(getprop ro.product.board) ";
case "$KI_PROPS" in
    *" $KI_TARGET"*) ;;
    *)
        for d in munch alioth apollo lmi thyme umi cmi cas pipa psyche dagu elish enuma; do
            case "$KI_PROPS" in
                *" $d"*) abort "This zip is for $KI_TARGET, but this device is $d. Aborting...";;
            esac;
        done;;
esac;

has_kernel() {
    [ -f "$1/Image" ] || [ -f "$1/Image.xz" ];
}

stage_kernel() {
    if [ -f "$1/Image.xz" ]; then
        ui_print "  -> Decompressing kernel image...";
        if command -v xzcat >/dev/null 2>&1; then
            xzcat "$1/Image.xz" > "$AKHOME/Image" || abort "  ! Failed to decompress $1/Image.xz";
        elif [ -x "$AKHOME/tools/busybox" ]; then
            "$AKHOME/tools/busybox" xzcat "$1/Image.xz" > "$AKHOME/Image" || abort "  ! Failed to decompress $1/Image.xz";
        else
            abort "  ! xzcat not available to decompress $1/Image.xz";
        fi;
    elif [ -f "$1/Image" ]; then
        [ "$1" != "$AKHOME" ] && cp -f "$1/Image" "$AKHOME/Image";
    fi;
}

# Pick kernel Image (Advanced Multi-Stage ROM Detection)
if has_kernel "$AKHOME/kernels/miui" && has_kernel "$AKHOME/kernels/aosp"; then
    IS_MIUI=0;
    IS_AOSP=0;
    IS_OPLUS=0;
    ROM_TYPE="";
    ROM_DETAIL="";

    # 1. Check for manual override flags
    if [ -f /tmp/aosp ] || [ -f /sdcard/aosp ] || [ -f /data/aosp ]; then
        IS_AOSP=1;
        ROM_TYPE="AOSP (Manual Override)";
    elif [ -f /tmp/miui ] || [ -f /sdcard/miui ] || [ -f /data/miui ] || [ -f /tmp/hyperos ] || [ -f /sdcard/hyperos ]; then
        IS_MIUI=1;
        ROM_TYPE="MIUI / HyperOS (Manual Override)";
    elif [ -f /tmp/oplus ] || [ -f /sdcard/oplus ] || [ -f /data/oplus ] || \
         [ -f /tmp/oos ] || [ -f /sdcard/oos ] || [ -f /data/oos ] || \
         [ -f /tmp/coloros ] || [ -f /sdcard/coloros ] || [ -f /data/coloros ] || \
         [ -f /tmp/realme ] || [ -f /sdcard/realme ] || [ -f /data/realme ] || \
         [ -f /tmp/realmeui ] || [ -f /sdcard/realmeui ] || [ -f /data/realmeui ]; then
        IS_OPLUS=1;
        ROM_TYPE="ColorOS / OxygenOS / RealmeUI Port (Manual Override)";
    fi;

    # 2. Check live getprop, only when flashed from booted Android (ksud / FK Kernel Manager).
    # In recovery getprop returns the recovery's own props, not the installed ROM's.
    if [ "$IS_AOSP" -eq 0 ] && [ "$IS_MIUI" -eq 0 ] && [ "$IS_OPLUS" -eq 0 ] && [ "$BOOTMODE" = "true" ]; then
        if command -v getprop >/dev/null 2>&1; then
            OPLUS_PROP=$(getprop ro.build.version.oplusrom 2>/dev/null);
            [ -z "$OPLUS_PROP" ] && OPLUS_PROP=$(getprop ro.coloros.version 2>/dev/null);
            [ -z "$OPLUS_PROP" ] && OPLUS_PROP=$(getprop ro.oxygen.version 2>/dev/null);
            [ -z "$OPLUS_PROP" ] && OPLUS_PROP=$(getprop ro.build.version.opporom 2>/dev/null);
            [ -z "$OPLUS_PROP" ] && OPLUS_PROP=$(getprop ro.realme.version 2>/dev/null);
            [ -z "$OPLUS_PROP" ] && OPLUS_PROP=$(getprop ro.oplus.image.my_product.version 2>/dev/null);
            [ -z "$OPLUS_PROP" ] && OPLUS_PROP=$(getprop ro.build.oplus_version 2>/dev/null);

            BRAND=$(getprop ro.product.system.brand 2>/dev/null);
            [ -z "$BRAND" ] && BRAND=$(getprop ro.product.brand 2>/dev/null);
            [ -z "$BRAND" ] && BRAND=$(getprop ro.product.vendor.brand 2>/dev/null);

            MANUF=$(getprop ro.product.system.manufacturer 2>/dev/null);
            [ -z "$MANUF" ] && MANUF=$(getprop ro.product.manufacturer 2>/dev/null);

            DISP_ID=$(getprop ro.build.display.id 2>/dev/null);

            OS_NAME=$(getprop ro.mi.os.version.name 2>/dev/null);
            MIUI_NAME=$(getprop ro.miui.ui.version.name 2>/dev/null);
            BUILD_INC=$(getprop ro.build.version.incremental 2>/dev/null);
            SYS_NAME=$(getprop ro.product.system.name 2>/dev/null);
            SYS_MODEL=$(getprop ro.product.system.model 2>/dev/null);

            # Check OPlus first (ColorOS / OxygenOS / RealmeUI)
            if [ -n "$OPLUS_PROP" ]; then
                IS_OPLUS=1;
                ROM_TYPE="OPlus Port (ColorOS / OxygenOS / RealmeUI)";
                ROM_DETAIL="$OPLUS_PROP";
            elif echo "$BRAND $MANUF $DISP_ID" | grep -i -q -E "oneplus|oppo|realme|coloros|oxygenos|realmeui"; then
                IS_OPLUS=1;
                ROM_TYPE="OPlus Port (ColorOS / OxygenOS / RealmeUI)";
                ROM_DETAIL="${DISP_ID:-$BRAND}";
            elif [ -n "$OS_NAME" ] || echo "$BUILD_INC" | grep -q -E "^([0-9]+)?OS[0-9]"; then
                IS_MIUI=1;
                ROM_TYPE="Xiaomi HyperOS";
                ROM_DETAIL="${OS_NAME:-$BUILD_INC}";
            elif [ -n "$MIUI_NAME" ] || echo "$BUILD_INC" | grep -q -E "^V[0-9]"; then
                IS_MIUI=1;
                ROM_TYPE="Xiaomi MIUI";
                ROM_DETAIL="${MIUI_NAME:-$BUILD_INC}";
            fi;
            # No positive signature: let the filesystem inspection below decide.
            # ro.product.system.name is set on every ROM ("mainline" on HyperOS
            # ports), so it can't mean AOSP.
        fi;
    fi;

    # 3. Recovery inspection with dynamic partition & A/B slot resolution
    if [ "$IS_AOSP" -eq 0 ] && [ "$IS_MIUI" -eq 0 ] && [ "$IS_OPLUS" -eq 0 ]; then
        # Detect active slot
        SLOT=$(getprop ro.boot.slot_suffix 2>/dev/null);
        [ -z "$SLOT" ] && SLOT=$(grep -o 'androidboot\.slot_suffix=[^ ]*' /proc/cmdline 2>/dev/null | cut -d= -f2);

        # Mount system partition if not already mounted
        SYSTEM_MOUNTED=0;
        if [ ! -f /system/build.prop ] && [ ! -f /system/system/build.prop ] && [ ! -f /system_root/system/build.prop ]; then
            mkdir -p /s_chk 2>/dev/null;
            for dev in "/dev/block/mapper/system$SLOT" "/dev/block/mapper/system" \
                       "/dev/block/bootdevice/by-name/system$SLOT" "/dev/block/bootdevice/by-name/system"; do
                if [ -b "$dev" ]; then
                    mount -o ro "$dev" /s_chk 2>/dev/null && { SYSTEM_MOUNTED=1; break; };
                fi;
            done;
        fi;

        # Mount product partition if available
        PRODUCT_MOUNTED=0;
        if [ ! -f /product/build.prop ] && [ ! -f /product/etc/build.prop ]; then
            mkdir -p /p_chk 2>/dev/null;
            for dev in "/dev/block/mapper/product$SLOT" "/dev/block/mapper/product" \
                       "/dev/block/bootdevice/by-name/product$SLOT" "/dev/block/bootdevice/by-name/product"; do
                if [ -b "$dev" ]; then
                    mount -o ro "$dev" /p_chk 2>/dev/null && { PRODUCT_MOUNTED=1; break; };
                fi;
            done;
        fi;

        # Mount my_product partition if present (Universal hallmark of OPlus / ColorOS / OxygenOS)
        MY_PRODUCT_MOUNTED=0;
        if [ ! -d /my_product ] || [ ! -f /my_product/build.prop ]; then
            mkdir -p /m_chk 2>/dev/null;
            for dev in "/dev/block/mapper/my_product$SLOT" "/dev/block/mapper/my_product" \
                       "/dev/block/bootdevice/by-name/my_product$SLOT" "/dev/block/bootdevice/by-name/my_product"; do
                if [ -b "$dev" ]; then
                    mount -o ro "$dev" /m_chk 2>/dev/null && { MY_PRODUCT_MOUNTED=1; break; };
                fi;
            done;
        fi;

        # 3a. Universal check for ALL ColorOS / OxygenOS / RealmeUI ports:
        # Check OPlus proprietary partitions, mount points, framework, and vendor port files
        OPLUS_INDICATORS="/my_product/build.prop /my_product/etc/build.prop /m_chk/build.prop /m_chk/etc/build.prop \
                          /s_chk/my_product /s_chk/system/my_product /s_chk/system/framework/oplus-framework.jar \
                          /s_chk/system/framework/coloros-framework.jar /system/framework/oplus-framework.jar \
                          /system/framework/coloros-framework.jar /s_chk/system/priv-app/OplusSystemUI \
                          /s_chk/priv-app/OplusSystemUI /system/priv-app/OplusSystemUI \
                          /s_chk/system/priv-app/ColorOSSystemUI /system/priv-app/ColorOSSystemUI \
                          /s_chk/system/etc/oplusVersion /s_chk/etc/oplusVersion /system/etc/oplusVersion \
                          /s_chk/system/etc/oppoVersion /s_chk/etc/oppoVersion /system/etc/oppoVersion \
                          /vendor/euclid /s_chk/vendor/euclid /p_chk/vendor/euclid";

        for f in $OPLUS_INDICATORS; do
            if [ -e "$f" ]; then
                IS_OPLUS=1;
                ROM_TYPE="OPlus Port (ColorOS / OxygenOS / RealmeUI)";
                ROM_DETAIL="$(basename "$f")";
                break;
            fi;
        done;

        # Check vendor port files across all porters (e.g. Danda's OemPorts, SGSI, etc.)
        if [ "$IS_OPLUS" -eq 0 ]; then
            if ls /vendor/OemPorts*.prop >/dev/null 2>&1 || \
               ls /vendor/etc/init/OemPorts*.rc >/dev/null 2>&1 || \
               ls /system/etc/OemPorts*.prop >/dev/null 2>&1 || \
               ls /s_chk/system/etc/OemPorts*.prop >/dev/null 2>&1; then
                IS_OPLUS=1;
                ROM_TYPE="OPlus Port (OemPorts signatures verified)";
            fi;
        fi;

        # Parse build.prop files across all standard & vendor/product partitions
        PROP_LIST="/system_root/system/build.prop /system/system/build.prop /system/build.prop /system/etc/build.prop \
                   /s_chk/system/build.prop /s_chk/build.prop /s_chk/etc/build.prop \
                   /p_chk/etc/build.prop /p_chk/build.prop /product/etc/build.prop /product/build.prop \
                   /m_chk/etc/build.prop /m_chk/build.prop /my_product/etc/build.prop /my_product/build.prop \
                   /vendor/build.prop /vendor/etc/build.prop /vendor/euclid/euclid.prop";

        # Check OPlus props in files
        if [ "$IS_OPLUS" -eq 0 ]; then
            for prop in $PROP_LIST; do
                if [ -f "$prop" ]; then
                    OPLUS_FIND=$(grep -E "^(ro\.build\.version\.(oplus|oppo)rom|ro\.(coloros|oxygen|realme)\.version|ro\.oplus\.image\.my_product\.version)=" "$prop" 2>/dev/null | head -n 1 | cut -d= -f2);
                    if [ -n "$OPLUS_FIND" ]; then
                        IS_OPLUS=1;
                        ROM_TYPE="OPlus Port (ColorOS / OxygenOS / RealmeUI)";
                        ROM_DETAIL="$OPLUS_FIND";
                        break;
                    fi;
                    OPLUS_BRAND_FIND=$(grep -E "^ro\.product\.(system\.)?(brand|manufacturer)=(OnePlus|OPPO|realme)" "$prop" 2>/dev/null | head -n 1);
                    if [ -n "$OPLUS_BRAND_FIND" ]; then
                        IS_OPLUS=1;
                        ROM_TYPE="OPlus Port (ColorOS / OxygenOS / RealmeUI)";
                        ROM_DETAIL="$(echo "$OPLUS_BRAND_FIND" | cut -d= -f2)";
                        break;
                    fi;
                fi;
            done;
        fi;

        # Check Xiaomi proprietary app structures (genuine MIUI / HyperOS framework only)
        if [ "$IS_OPLUS" -eq 0 ] && [ "$IS_MIUI" -eq 0 ]; then
            MIUI_DIRS="/s_chk/system/priv-app/MiuiSystemUI /s_chk/priv-app/MiuiSystemUI \
                       /system_ext/priv-app/MiuiSystemUI \
                       /system_root/system/priv-app/MiuiSystemUI /system/priv-app/MiuiSystemUI \
                       /p_chk/priv-app/MiuiSystemUI /product/priv-app/MiuiSystemUI \
                       /s_chk/system/framework/miui.jar /system_root/system/framework/miui.jar";
            for d in $MIUI_DIRS; do
                if [ -e "$d" ]; then
                    IS_MIUI=1;
                    ROM_TYPE="Xiaomi MIUI / HyperOS (framework verified)";
                    break;
                fi;
            done;
        fi;

        # Check HyperOS / MIUI signature props (including E404 region detection)
        if [ "$IS_OPLUS" -eq 0 ] && [ "$IS_MIUI" -eq 0 ]; then
            for prop in $PROP_LIST; do
                if [ -f "$prop" ]; then
                    HOS_VAL=$(grep -E "^ro\.mi\.os\.version\.name=" "$prop" 2>/dev/null | head -n 1 | cut -d= -f2);
                    MIUI_VAL=$(grep -E "^ro\.miui\.ui\.version\.name=" "$prop" 2>/dev/null | head -n 1 | cut -d= -f2);
                    INC_VAL=$(grep -E "^ro\.build\.version\.incremental=" "$prop" 2>/dev/null | head -n 1 | cut -d= -f2);
                    REGION_VAL=$(grep -E "^ro\.(vendor\.)?miui\.build\.region=" "$prop" 2>/dev/null | head -n 1 | cut -d= -f2);

                    if [ -n "$HOS_VAL" ] || echo "$INC_VAL" | grep -q -E "^([0-9]+)?OS[0-9]"; then
                        IS_MIUI=1;
                        ROM_TYPE="Xiaomi HyperOS";
                        ROM_DETAIL="${HOS_VAL:-$INC_VAL}";
                        break;
                    elif [ -n "$MIUI_VAL" ] || echo "$INC_VAL" | grep -q -E "^V[0-9]"; then
                        IS_MIUI=1;
                        ROM_TYPE="Xiaomi MIUI";
                        ROM_DETAIL="${MIUI_VAL:-$INC_VAL}";
                        break;
                    elif case "$REGION_VAL" in cn|in|ru|id|eu|tr|tw|gb|global|mx|jp|kr|lm|cl|mi) true;; *) false;; esac; then
                        IS_MIUI=1;
                        ROM_TYPE="Xiaomi MIUI / HyperOS";
                        ROM_DETAIL="Region: $REGION_VAL";
                        break;
                    fi;
                fi;
            done;
        fi;

        # Check distinctive AOSP / Custom ROM signature props
        if [ "$IS_OPLUS" -eq 0 ] && [ "$IS_MIUI" -eq 0 ]; then
            for prop in $PROP_LIST; do
                if [ -f "$prop" ]; then
                    AOSP_MATCH=$(grep -i -E "lineage|crdroid|evolution|pixel|arrow|havoc|aosp|corvus|spark|matrixx|rising|cherish|derp|paranoid|hentai|superior|axion|yaap|voltage|elixir" "$prop" 2>/dev/null | head -n 1);
                    if [ -n "$AOSP_MATCH" ]; then
                        IS_AOSP=1;
                        ROM_TYPE="AOSP / Custom ROM";
                        break;
                    fi;
                fi;
            done;
        fi;

        # Clean up temporary inspection mounts
        [ "$SYSTEM_MOUNTED" -eq 1 ] && { umount /s_chk 2>/dev/null; rm -rf /s_chk 2>/dev/null; };
        [ "$PRODUCT_MOUNTED" -eq 1 ] && { umount /p_chk 2>/dev/null; rm -rf /p_chk 2>/dev/null; };
        [ "$MY_PRODUCT_MOUNTED" -eq 1 ] && { umount /m_chk 2>/dev/null; rm -rf /m_chk 2>/dev/null; };
    fi;

    # Apply selected kernel Image and matching DTB
    ui_print "--------------------------------------";
    if [ "$IS_OPLUS" -eq 1 ]; then
        if [ -n "$ROM_DETAIL" ]; then
            ui_print "  -> ROM Detected : ${ROM_TYPE:-ColorOS / OxygenOS / RealmeUI Port} ($ROM_DETAIL)";
        else
            ui_print "  -> ROM Detected : ${ROM_TYPE:-ColorOS / OxygenOS / RealmeUI Port}";
        fi;
        ui_print "  -> Compatibility: Universal OPlus Port Mode";
        ui_print "  -> Kernel Target: OEM Display variant (Xiaomi DSI timings)";
        ui_print "  -> Stub Drivers : OPlus Watchdog & Daemons Bypass active";
        rom_arg="rom_port";
        if has_kernel "$AKHOME/kernels/coloros"; then
            stage_kernel "$AKHOME/kernels/coloros";
            [ -f "$AKHOME/kernels/coloros/dtb" ] && cp -f "$AKHOME/kernels/coloros/dtb" "$AKHOME/dtb_vendor";
        else
            stage_kernel "$AKHOME/kernels/miui";
            [ -f "$AKHOME/kernels/miui/dtb" ] && cp -f "$AKHOME/kernels/miui/dtb" "$AKHOME/dtb_vendor";
        fi;
    elif [ "$IS_MIUI" -eq 1 ] && [ "$IS_AOSP" -eq 0 ]; then
        rom_arg="rom_oem";
        if [ -n "$ROM_DETAIL" ]; then
            ui_print "  -> ROM Detected : $ROM_TYPE ($ROM_DETAIL)";
        else
            ui_print "  -> ROM Detected : ${ROM_TYPE:-Xiaomi MIUI / HyperOS}";
        fi;
        ui_print "  -> Kernel Target: MIUI / HyperOS";
        stage_kernel "$AKHOME/kernels/miui";
        [ -f "$AKHOME/kernels/miui/dtb" ] && cp -f "$AKHOME/kernels/miui/dtb" "$AKHOME/dtb_vendor";
    else
        rom_arg="rom_aosp";
        if [ -n "$ROM_DETAIL" ]; then
            ui_print "  -> ROM Detected : ${ROM_TYPE:-AOSP / Custom ROM} ($ROM_DETAIL)";
        else
            ui_print "  -> ROM Detected : ${ROM_TYPE:-AOSP / Custom ROM}";
        fi;
        ui_print "  -> Kernel Target: AOSP";
        stage_kernel "$AKHOME/kernels/aosp";
        [ -f "$AKHOME/kernels/aosp/dtb" ] && cp -f "$AKHOME/kernels/aosp/dtb" "$AKHOME/dtb_vendor";
    fi;
    ui_print "--------------------------------------";
elif has_kernel "$AKHOME/kernels/coloros"; then
    rom_arg="rom_port";
    ui_print "--------------------------------------";
    ui_print "  -> Kernel Target: ColorOS / OxygenOS / RealmeUI";
    ui_print "  -> Compatibility: Universal OPlus Port Mode";
    ui_print "--------------------------------------";
    stage_kernel "$AKHOME/kernels/coloros";
    [ -f "$AKHOME/kernels/coloros/dtb" ] && cp -f "$AKHOME/kernels/coloros/dtb" "$AKHOME/dtb_vendor";
elif has_kernel "$AKHOME/kernels/miui"; then
    rom_arg="rom_oem";
    ui_print "  -> Target: MIUI / HyperOS";
    stage_kernel "$AKHOME/kernels/miui";
    [ -f "$AKHOME/kernels/miui/dtb" ] && cp -f "$AKHOME/kernels/miui/dtb" "$AKHOME/dtb_vendor";
elif has_kernel "$AKHOME/kernels/aosp"; then
    rom_arg="rom_aosp";
    ui_print "  -> Target: AOSP";
    stage_kernel "$AKHOME/kernels/aosp";
    [ -f "$AKHOME/kernels/aosp/dtb" ] && cp -f "$AKHOME/kernels/aosp/dtb" "$AKHOME/dtb_vendor";
elif has_kernel "$AKHOME/kernels"; then
    rom_arg="rom_port";
    stage_kernel "$AKHOME/kernels";
    [ -f "$AKHOME/kernels/dtb" ] && cp -f "$AKHOME/kernels/dtb" "$AKHOME/dtb_vendor";
elif has_kernel "$AKHOME"; then
    rom_arg="${rom_arg:-rom_port}";
    stage_kernel "$AKHOME";
    [ -f "$AKHOME/kernels/dtb" ] && cp -f "$AKHOME/kernels/dtb" "$AKHOME/dtb_vendor";
fi;


# ----------------------------------------------------
# Interactive GPU & Voltage Profile Selector
# (Runs BEFORE flashing boot or vendor_boot)
# ----------------------------------------------------
CHOSEN_DTB="";

if [ -f "$AKHOME/dtb_oc" ] && [ -f "$AKHOME/dtb_stock" ]; then
    IS_RECOVERY=0;
    if [ "$BOOTMODE" = "false" ] || [ -z "$BOOTMODE" ] || [ -d /twres ] || [ -d /sbin ] || [ -f /sbin/recovery ] || grep -q "recovery" /proc/cmdline 2>/dev/null; then
        IS_RECOVERY=1;
    fi;

    if [ -f /sdcard/oc ] || [ -f /tmp/oc ] || [ -f /data/oc ] || [ -f /sdcard/Download/oc ]; then
        ui_print " -> Trigger file detected: Using OC + Undervolt (683 MHz)";
        CHOSEN_DTB="oc";
    elif [ "$IS_RECOVERY" -eq 1 ]; then
        ui_print " ";
        ui_print "----------------------------------------";
        ui_print " GPU Profile Selector:";
        ui_print "   (Vol +) OC + UV (683-150 MHz)";
        ui_print "   (Vol -) Stock   (670-300 MHz)";
        ui_print "----------------------------------------";
        ui_print " Waiting for key press (15s timeout, default: Stock)...";

        CHOSEN_DTB="stock";

        # Two independent key readers run side by side; the first one that
        # sees a press wins, so the selector works in TWRP and AERA alike:
        #  1. getevent (what works in TWRP). update-binary has bind-mounted the
        #     ROM's /system over the recovery's, so this is the ROM's getevent,
        #     which only starts if the ROM's runtime APEX mounted (not in AERA).
        #  2. The bundled busybox reading /dev/input directly (what works in
        #     AERA); its "cat" writes each event out immediately.
        BB="";
        [ -x "$AKHOME/tools/busybox" ] && BB="$AKHOME/tools/busybox";

        KEYDIR="/tmp/ak3_keys";
        GETEVENT_FILE="/tmp/ak3_getevent";
        rm -rf "$KEYDIR" "$GETEVENT_FILE";
        mkdir -p "$KEYDIR";

        READER_PIDS="";
        for p in getevent /system/bin/getevent /sbin/getevent /bin/getevent /system/xbin/getevent /vendor/bin/getevent; do
            if command -v "$p" >/dev/null 2>&1 || [ -x "$p" ]; then
                $p -l > "$GETEVENT_FILE" 2>/dev/null &
                READER_PIDS="$READER_PIDS $!";
                break;
            fi;
        done;

        # struct input_event is 16 bytes for a 32-bit reader, 24 for 64-bit.
        REC=16;
        [ -n "$BB" ] && [ "$($BB od -An -tu1 -j4 -N1 "$BB" 2>/dev/null | $BB tr -d ' ')" = "2" ] && REC=24;

        for dev in /dev/input/event*; do
            [ -c "$dev" ] || continue;
            $BB cat "$dev" > "$KEYDIR/${dev##*/}" 2>/dev/null &
            READER_PIDS="$READER_PIDS $!";
        done;

        timeout=15;
        start=$($BB date +%s 2>/dev/null || echo 0);

        while :; do
            key="";
            # getevent -l prints key names; match only those (a bare "0073"
            # also matches touch coordinates such as ABS_MT_POSITION_X 00000073).
            if [ -s "$GETEVENT_FILE" ]; then
                if $BB grep -q "KEY_VOLUMEUP" "$GETEVENT_FILE" 2>/dev/null; then
                    key="up";
                elif $BB grep -q "KEY_VOLUMEDOWN" "$GETEVENT_FILE" 2>/dev/null; then
                    key="down";
                fi;
            fi;
            # Raw events, fields as u16: ... type code value_lo value_hi.
            # Match a press (value 1) of KEY_VOLUMEUP (115) / KEY_VOLUMEDOWN (114).
            [ -z "$key" ] && key=$(for f in "$KEYDIR"/*; do
                      $BB od -An -tu2 -w$REC -v "$f" 2>/dev/null;
                  done | $BB awk -v n=$((REC / 2)) '
                      $(n - 3) == 1 && $(n - 1) == 1 && $n == 0 {
                          if ($(n - 2) == 115) { print "up"; exit }
                          if ($(n - 2) == 114) { print "down"; exit }
                      }');

            case "$key" in
                up)
                    ui_print "  Selected : OC + Undervolt (683-150 MHz)" " ";
                    CHOSEN_DTB="oc";
                    break;;
                down)
                    ui_print "  Selected : Stock Default (670 MHz)" " ";
                    CHOSEN_DTB="stock";
                    break;;
            esac;

            now=$($BB date +%s 2>/dev/null || echo 0);
            if [ "$start" -gt 0 ] && [ "$now" -gt 0 ] && [ $((now - start)) -ge $timeout ]; then
                ui_print "  ! Timeout reached, defaulting to: Stock Default (670 MHz)" " ";
                CHOSEN_DTB="stock";
                break;
            fi;

            $BB sleep 0.2 2>/dev/null || sleep 1 2>/dev/null || true;
        done;

        [ -n "$READER_PIDS" ] && kill $READER_PIDS 2>/dev/null;
        rm -rf "$KEYDIR" "$GETEVENT_FILE";
    else
        # Flashing from booted Android (KernelSU / Magisk / FKM app)
        ui_print " -> Flashing via App (non-recovery): Using default Stock Default (670 MHz)";
        CHOSEN_DTB="stock";
    fi;
fi;

# Apply chosen DTB to vendor_boot (default fallback is always safe Stock 670 MHz)
if [ "$CHOSEN_DTB" = "oc" ] && [ -f "$AKHOME/dtb_oc" ]; then
    cp -f "$AKHOME/dtb_oc" "$AKHOME/dtb_vendor";
elif [ -f "$AKHOME/dtb_stock" ]; then
    cp -f "$AKHOME/dtb_stock" "$AKHOME/dtb_vendor";
elif [ -f "$AKHOME/dtb_oc" ]; then
    cp -f "$AKHOME/dtb_oc" "$AKHOME/dtb_vendor";
fi;

# Preserve existing single-kernel dtb for vendor_boot before clearing boot dtb
if [ ! -f "$AKHOME/dtb_vendor" ] && [ -f "$AKHOME/dtb" ]; then
    cp -f "$AKHOME/dtb" "$AKHOME/dtb_vendor";
fi;

# DO NOT touch DTBO (preserve panel/touch drivers from ROM)
# Remove dtb from boot flashing stage (DTB on SM8250 belongs in vendor_boot)
rm -f "$AKHOME/dtb" "$AKHOME/dtbo.img" "$AKHOME/dtbo" 2>/dev/null;

# Verify that target Image exists before proceeding with flash
[ -s "$AKHOME/Image" ] || abort "  ! Kernel Image not found in $AKHOME (check kernels/ directory and zip integrity)";

# Ki Project's own ColorOS port runs real enforcing, which rom_port forces off.
# Checked here so every path above that picks rom_port is covered.
if [ "$rom_arg" = "rom_port" ]; then
    SLOT=$(getprop ro.boot.slot_suffix 2>/dev/null);
    [ -z "$SLOT" ] && SLOT=$(grep -o 'androidboot\.slot_suffix=[^ ]*' /proc/cmdline 2>/dev/null | cut -d= -f2);
    mkdir -p /k_chk 2>/dev/null;
    [ "$BOOTMODE" = "true" ] || mount -o ro "/dev/block/mapper/system$SLOT" /k_chk 2>/dev/null || \
        mount -o ro /dev/block/mapper/system /k_chk 2>/dev/null;
    if grep -qs "^ro\.build\.version\.oplusrom\.display=.*By Ki Project" /my_manifest/build.prop /k_chk/my_manifest/build.prop; then
        rom_arg="rom_oem";
        ui_print "  -> Ki Project ROM: real enforcing (rom_oem)";
    fi;
    umount /k_chk 2>/dev/null; rmdir /k_chk 2>/dev/null;
fi;

# 1. Flash Kernel Image to boot partition with e404 dynamic cmdline
ui_print "- Flashing kernel (boot)...";
split_boot;
patch_cmdline "e404_args" "e404_args=${rom_arg:-rom_oem},dtbo_oem,dtb_def,batt_def";
flash_boot;

# 2. Flash DTB to vendor_boot partition
if [ -f "$AKHOME/dtb_vendor" ]; then
    ui_print "- Flashing DTB to vendor_boot ...";
    block=vendor_boot;
    BLOCK=vendor_boot;
    reset_ak;
    rm -f "$AKHOME/Image";
    cp -f "$AKHOME/dtb_vendor" "$AKHOME/dtb";
    split_boot;
    flash_boot;
    rm -f "$AKHOME/dtb" "$AKHOME/dtb_vendor" "$AKHOME/dtb_oc" "$AKHOME/dtb_stock" 2>/dev/null;
fi;

# Setup NKM Bypass permissions and profiles on boot (if Magisk / KernelSU exists)
if [ -d /data/adb ]; then
    mkdir -p /data/adb/service.d /data/adb/post-fs-data.d;
    rm -f /data/adb/post-fs-data.d/00_early_adb.sh /data/adb/post-fs-data.d/00_maple.sh 2>/dev/null;

    cat << 'EOF' > /data/adb/service.d/00_nkm_bypass.sh
#!/system/bin/sh
# Avoid live sepolicy reloads during on_services: BakaSU policydb reloads race with HAL init (e.g. FPC)

# Battery & charging sysfs permissions
chmod 664 /sys/class/power_supply/battery/input_suspend 2>/dev/null
chmod 664 /sys/class/power_supply/battery/bypass_charging 2>/dev/null
chmod 664 /sys/class/power_supply/battery/charging_limit_current 2>/dev/null
chmod 644 /sys/class/power_supply/battery/battery_health 2>/dev/null
chmod 644 /sys/class/power_supply/battery/battery_cycle_count 2>/dev/null
chmod 664 /sys/class/power_supply/battery/battery_charging_enabled 2>/dev/null
chmod 664 /sys/class/power_supply/battery/charging_enabled 2>/dev/null

# Kernel tweak nodes permissions (controlled by user via Ki-Kernel Settings module)
chmod 644 /sys/kernel/ki_profile/* 2>/dev/null
chmod 666 /sys/kernel/ki_profile/thermal_throttle 2>/dev/null
chmod 666 /dev/ntsync 2>/dev/null
chcon u:object_r:gpu_device:s0 /dev/ntsync 2>/dev/null
chmod 666 /sys/devices/platform/kcal_ctrl.0/* 2>/dev/null
chmod 644 /sys/kernel/mm/lru_gen/* 2>/dev/null
chmod 644 /proc/mglru 2>/dev/null
chmod 664 /proc/bypass_charging 2>/dev/null
chmod 664 /sys/kernel/dyn_fsync/* 2>/dev/null
chmod 664 /sys/module/sync/parameters/fsync_enabled 2>/dev/null
chmod 666 /sys/kernel/gpu/gpu_governor 2>/dev/null
chmod 666 /sys/kernel/gpu/gpu_force_683 2>/dev/null
chmod 666 /sys/kernel/gpu/gpu_clocks 2>/dev/null
chmod 666 /sys/class/kgsl/kgsl-3d0/max_gpuclk 2>/dev/null
chmod 666 /sys/class/kgsl/kgsl-3d0/min_clock_mhz 2>/dev/null
chmod 666 /sys/class/kgsl/kgsl-3d0/idle_timer 2>/dev/null
chmod 666 /sys/touchpanel/double_tap 2>/dev/null
chmod 666 /sys/touchpanel/reversed_keys 2>/dev/null
chmod 666 /sys/class/drm/card0-DSI-*/dimming 2>/dev/null
chmod 666 /sys/class/drm/card0-DSI-*/dc_dimming 2>/dev/null
chmod 666 /sys/class/drm/card0-DSI-*/disp_param 2>/dev/null
chmod 666 /sys/devices/platform/soc/soc:qcom,dsi-display-primary/disp_param 2>/dev/null
chmod 666 /sys/devices/platform/soc/soc:qcom,dsi-display-primary/dimming 2>/dev/null
chmod 666 /sys/devices/platform/soc/soc:qcom,dsi-display-primary/dc_dimming 2>/dev/null
chmod 666 /sys/devices/platform/soc/soc:qcom,dsi-display-primary/hbm 2>/dev/null
chmod 666 /sys/devices/virtual/mi_display/disp_feature/disp-DSI-*/disp_param 2>/dev/null
chmod 666 /sys/devices/virtual/mi_display/disp_feature/disp-DSI-*/dimming 2>/dev/null
chmod 666 /sys/block/zram0/comp_algorithm 2>/dev/null

# Fast charge nodes permissions (values controlled by Ki-Kernel Settings module / defaults)
chmod 666 /sys/class/power_supply/battery/screen_on_fast_charge 2>/dev/null
chmod 666 /sys/kernel/fast_charge/screen_on_fast_charge 2>/dev/null
chmod 666 /sys/class/power_supply/battery/force_fast_charge 2>/dev/null
chmod 666 /sys/kernel/fast_charge/force_fast_charge 2>/dev/null
chmod 666 /proc/fast_charge 2>/dev/null
chmod 666 /sys/class/power_supply/usb/pd_authentication 2>/dev/null
chmod 666 /sys/class/power_supply/battery/fastcharge_mode 2>/dev/null
chmod 666 /sys/class/power_supply/bms/fastcharge_mode 2>/dev/null
chmod 666 /sys/class/power_supply/bms/authentic 2>/dev/null

# Wakelock blocker permissions
chmod 666 /sys/kernel/wakelock_blocker/wake_lock 2>/dev/null
chmod 666 /sys/kernel/wakelock_blocker/debug 2>/dev/null
chmod 666 /sys/class/misc/boeffla_wakelock_blocker/wakelock_blocker 2>/dev/null
chmod 666 /sys/class/misc/boeffla_wakelock_blocker/debug 2>/dev/null
chmod 666 /sys/devices/virtual/misc/boeffla_wakelock_blocker/wakelock_blocker 2>/dev/null

# OPlus / ColorOS / OxygenOS stub nodes permissions
chmod 644 /proc/oplusVersion/* 2>/dev/null
chmod 644 /proc/oplus_charger/* 2>/dev/null
chmod 666 /proc/theiaPwkReport 2>/dev/null
chmod 666 /proc/bootprof 2>/dev/null
chmod 666 /proc/storage/buf_log 2>/dev/null
chmod 666 /proc/oplus_storage/io_metrics/forever/* 2>/dev/null
chmod 666 /proc/oplus_scheduler/sched_assist/* 2>/dev/null
chmod 666 /proc/oplus_scheduler/sched_assist/audio/* 2>/dev/null
chmod 666 /proc/oplus_frame_boost/* 2>/dev/null
chmod 666 /proc/oplus_binder/* 2>/dev/null
chmod 666 /proc/sys/fbg/* 2>/dev/null
chmod 666 /proc/oplus_afs_config/afs_config 2>/dev/null
chmod 666 /proc/oplus_mem/memory_monitor 2>/dev/null
chmod 666 /proc/devinfo/lcd* 2>/dev/null
chmod 666 /sys/class/oplus_chg/*/* 2>/dev/null

# Tethering & Hotspot fixes for AOSP Android 16+
setprop net.tethering.noprofile 1 2>/dev/null

EOF
    if [ -f /data/adb/service.d/00_nkm_bypass.sh ]; then
        chmod 755 /data/adb/service.d/00_nkm_bypass.sh;
        ui_print "- Configuring security & bypass nodes...";
    fi;
fi;

ui_print " ";
ui_print "- Done! Reboot and enjoy.";
ui_print " ";
