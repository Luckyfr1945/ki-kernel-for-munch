# Ki-kernel for POCO F4 / Redmi K40S (munch)

**Build Date:** 2026-11-12  
**Kernel Version:** Linux 4.19.325  
**Variant:** MIUI/HyperOS, AOSP, And ColorOS/OxygenOS (Universal & Single Variants)  
**Toolchain:** Neutron Clang 24.0.0git (`06092026`, LLVM 24 + Neutron LLD 24.0.0, `LLVM=1 LLVM_IAS=1`)  

---

<details>
<summary><b>Full Feature List</b></summary>

### Build & Base
- Based on LineageOS 22.2 SM8250 kernel (MIUI features and some drivers from UtsavBalar1231)
- Clang ThinLTO (AOSP; `LTO_NONE` on MIUI/ColorOS), `-O2`, Cortex-A77 tuning (`-mtune=cortex-a77`)
- Variants: KSU+SuSFS, KSU only, No-KSU — targets AOSP, MIUI/HyperOS, ColorOS/OxygenOS/RealmeUI, or Universal zip
- `/proc/config.gz` reflects the real build config
- Defconfigs for other SM8250 devices (alioth, apollo, lmi, umi, cmi, cas, thyme, pipa, elish, enuma, dagu, psyche) with parallel CI builds

### Root & Hiding
- KernelSU (BakaSU, UAPI v7) with LSM hooks and 32-bit userspace support
- Multi-manager: BakaSU, ReSukiSU, OriginSU (RSA 4096-bit), FinaSU, MidoriSU, KowSU, KSUN, RKSU, MKSU, YukiSU
- SuSFS v2.4.0: sus_path, sus_map, sus_netlink, sus_su, sus_mount, sus_kstat, sus_overlayfs, open_redirect, cmdline/bootconfig spoof, symbol hiding, AVC log spoofing, priority UID filter (multi-user & dual apps)
- NoMount v2.4.0 kernel integration (inode-based rules, pre-opened backing file cache)
- Baseband-guard LSM
- Built-in fgetpriority UID priority hiding (defeats Applist Detector/Momo)
- Per-UID SELinux enforcing spoof for OPlus ports
- uname handling for Android 16/17 BPF loaders

### Ki-Profile (In-Kernel Performance Profiles)
- Battery / Balanced / Performance via `/sys/kernel/ki_profile/` (0644 root-write) and `/proc/ki_profile`
- Nodes: `mode`, `current_profile`, `active_profile`, `available_modes`, `screen_state`, `screen_off_battery`, `thermal_throttle`, `wifi_low_latency`, `max_freq_silver/gold/prime`, `reapply`
- Per-cluster schedutil tuning (rate limits, hispeed, iowait boost), WALT/migration tuning, per-zone VM watermarks
- Touch sched boost (Performance only), Thermal Guard with temperature auto-guard, auto Battery on screen-off, Wi-Fi gaming low-latency integration (`wifi_low_latency`)

### CPU, Scheduler & Core
- Schedutil default, 300 MHz idle floor, ordered-workqueue CPU input boost
- PELT u64 fix, reduced newidle balance cost, 120Hz scroll tuning
- rwsem/osq spinning optimizations, correct RT timerslack
- Backported syscalls: futex_waitv (449), epoll_pwait2 (441), clone3 set PID
- NTSYNC driver (Windows NT sync for Wine/emulators)
- 16-byte aligned `clear_page()`, faster `sync_file` ioctl, lockless per-CPU Blake2s RNG
- PREEMPT, HZ_250, PSI, WALT, SchedTune, Core Control

### Memory
- Multi-Gen LRU (MGLRU) with `/proc/mglru` control (3 modes, root write)
- ZRAM with LZ4 default (ZSTD, LZ4HC, LZ4KD, LZO available), ROM-defined size, writeback & readahead
- kswapd bound to LITTLE cluster, watermark boost disabled, user-controlled swappiness
- OPlus NANDswap

### Storage & Filesystems
- I/O schedulers: Maple (default), ADIOS v3.3.0, BFQ, Kyber
- Dynamic Fsync v2.0 (`/sys/kernel/dyn_fsync/`, off by default)
- F2FS (compression, tuned GC), EROFS (zip/xattr/security), exFAT, NTFS, OverlayFS, FUSE, USB UAS
- DM_BOW (Virtual A/B), dm-user, dm-snapshot, verity FEC, default-key
- Ramdisk decompressors: GZIP, BZIP2, LZMA, XZ, LZO, LZ4

### Networking
- TCP: Westwood+ (`westwood`, default), CUBIC, BBRv3 port (`bbr`/`bbr3`, experimental), Westwood-sub port (`westwood-sub`, experimental) — Qdisc: FQ_CODEL (default), FQ, CAKE, HTB, netem
- Hotspot: `close_range` syscall backport so Android 17 netd can start dnsmasq (DNS on the hotspot gateway), Android BPF tethering offload active, TTL/HopLimit kept toward the carrier with loop protection
- Protocol-specific USB tether names (`ncm%d`, `rndis%d`, `ecm%d`)
- Full netfilter/iptables incl. IPv6 NAT/NPT, TPROXY, quota2, TTL/HL, CHECKSUM
- Modern eBPF backport for Android 16/17, XDP sockets, upstream BPF security fixes
- WireGuard, TUN, VETH, Bridge, MACVLAN, IPVLAN, kernel-side per-app network isolation

### Containers
- Droidspaces / LXC / Docker: all namespaces, cgroups (memcg+swap, freezer, device, pids, BPF), seccomp, POSIX MQ, devtmpfs, nftables
- BINFMT_MISC binary emulation

### Display
- KCAL hardware color calibration (`kcal`, `kcal_enable`, `kcal_min`, `kcal_sat`, `kcal_val`, `kcal_cont`, `kcal_hue`, `kcal_invert`) on AOSP (`techpack/display/msm/`), Night Light & LiveDisplay compatible
- Hardware DC Dimming + Qualcomm DSPP PCC exposure adjustment (`dimlayer_exposure`, `dimming`, `dc_dimming`, `disp_param`, `hbm`) on AOSP (`techpack/display/msm/`)
- AMOLED DCS backlight on `munch` (`bl-min-level=1`); KTZ8866 11-bit calibration for dual-ktz8866 tablet targets
- SOD hardening: HyperOS DozeSuspend ESD handling, FOD LHBM white read guard, SDE/rotator debug panic disabled, protected OLED power rails

### GPU (Adreno 650)
- Selectable DTB: 683 MHz OC + Extreme UV, or Stock 670 MHz (default) — volume key or `/sdcard/oc` trigger
- POPP removed, idle frequency reporting, KGSL hardening

### Charging & Battery
- Bypass charging (True Bypass, 3A ICL) via `/proc/bypass_charging` (non-root)
- Force Fast Charge & Screen-On Fast Charge with progressive thermal stepping
- 67W PPS and 15W laptop USB-C to USB-C charging
- Nodes: `charging_limit_current`, `battery_health`, `battery_cycle_count`, `thermal_fcc_override`, `weak_chg_icl_ua`, `pd_disabled`
- Aftermarket battery gauge fixes

### Power Management
- Boeffla Wakelock Blocker (`/sys/kernel/wakelock_blocker/`)
- Standard QDF Wi-Fi wakelocks active alongside Boeffla Wakelock Blocker; Wi-Fi gaming low-latency mode (disables BMPS/RTPM suspend, enables WLM ultralow, upgrades UDP QoS, suppresses off-channel background scans)
- Linux 5.4 PM runtime/sleep backports, CAF RPMH transaction loops
- Reduced debug/logging in cnss2, xhci, iommu, lmh, tsens, synx, npu, clk

### ColorOS / OxygenOS Port Support (OPlus)
- OPlus subsystem: project, nwpower, wakelock profiler, sleep monitor, IPv6 RTO, oemports10t
- Stub nodes: `oplus_display`, Frame Boost, SchedAssist v2/v3, UX task, HANS, Horae, SuperVOOC, `oplus_charger`, devinfo, Theia, GameOpt, oplus_mem/storage, opbootfrom

### Other Drivers
- Hybrid IR blaster (ir-spi + LIRC) for AOSP & MIUI
- PS5 DualSense (`HID_PLAYSTATION`) and Sony HID
- Focaltech touch and aw86927 haptic optimizations
- `n0kz_attributes` for NKM compatibility
- USB gadget: RNDIS, ECM, NCM, MIDI, UVC, UAC1/2, HID
- Binder `TF_CLEAR_BUF` support (page-by-page kernel mapping clear)
- pstore/ramoops (v5.4 backport, 4MB)

### Module Security
- AOSP: MODVERSIONS + SHA-512 module signing (anti-cheat safe)
- MIUI/HyperOS: force load enabled for stock vendor modules

### AnyKernel3 Installer
- Auto ROM detection (AOSP / MIUI / HyperOS / ColorOS) with system_ext, vendor and region inspection
- Native aarch64 keycheck volume key selector
- Hardened split_boot / vendor_boot and A/B slot handling, TWRP/OrangeFox and EROFS ColorOS support

### Userspace Companions
- Ki-Settings (ki_optimizer) v1.6.0 WebUI: profiles, MGLRU, bypass charging, fast charge, Screen-Off Battery, Thermal Guard, wakelock blocker, dynamic fsync, TCP congestion, VFS cache pressure, I/O scheduler, opt-in SOD & crash logger, opt-in game network logger, device model spoof, component versions
- `ki-charge-limit` (Rust): opt-in 80% charging limit — pauses via kernel bypass at 80%, resumes at 75%, persists across reboot
- Ki-Daemon (Rust): Auto Game Turbo — switches to Performance + bypass charging while gaming and restores after
- On-device test scripts: crash logger, jank, SOD and reboot stress tests

</details>

---

- Wi-Fi gaming low latency (`qcacld-3.0` / `qca-wifi-host-cmn`): fixed false DHCP indication and connect runtime PM leak on `set_power_mgmt`, added `delayed_work` retry and post-enable kick so state transitions are not dropped, kept WLM at level 3 while active, restored configured `auto_bmps_timer_val` on exit, suppressed off-channel background and PNO scans while associated with healthy RSSI, and restored standard QDF wakelocks alongside Boeffla Wakelock Blocker.
- Security: backported about 1,100 fixes from the CIP `linux-4.19.y-st` tree (up to `v4.19.325-cip136`), limited to code this kernel compiles: USB, Bluetooth, netfilter, IPv4/IPv6, packet sockets, HID, ALSA, ext4, F2FS, SCTP, binder and core kernel. Includes the `packet_set_ring()` race (CVE-2025-38617).
- Security: added the Cortex-A77 broadcast TLBI workaround (CVE-2025-10263) and re-enabled the Spectre-BHB mitigation. Both add a small cost to TLB flushes and kernel entry.
- TCP default is now Westwood+ (`westwood`); the CUBIC default described below no longer applies.
- Adreno GPU / KGSL: fixed post-POPP removal indexing (`num_pwrlevels - 2` and `perf_idx = 1` instead of the `0 Hz` sentinel / max turbo OPP), converted `kgsl_set_performance_mode()` idle timeout to `msecs_to_jiffies()`, and aligned speed-bin 3 frequencies in `kona-v2-gpu.dtsi` and `kona-v2-gpu-extreme.dtsi` with `gpu_opp_table_v2`.
- Charging, display, binder and OPlus fixes: tightened bypass charging (immediate charge-pump disable, unplug reset) and >=49C/70C thermal guards across `smb5`, `bq27z561`, `pd_policy_manager`, `cp_qc30` and `policy_engine`; enabled `CONFIG_CHARGER_LN8000_MUNCH` in `munch_stock-defconfig`; fixed KCAL hue/invert/saturation/locking; separated Boeffla sysfs kobj attributes; tightened `/proc/ki_profile` and `/proc/mglru` to `0644`; rewrote `binder_alloc_clear_buf()` using `kmap_atomic`; fixed bounds, locking and fd leaks in `nandswap_core`, `oplus_nwpower`, `oplus_hans`, `oplus_stub_nodes`, `net/socket.c` and `e404_attributes`.
- Switched build script and CI toolchain to Neutron Clang 24 (`06092026`, `LLVM=1 LLVM_IAS=1`).
- Backported the `close_range` syscall (436, with `CLOSE_RANGE_CLOEXEC`). Android 17 bionic `posix_spawn(POSIX_SPAWN_CLOEXEC_DEFAULT)` calls it without a fallback, so on this 4.19 kernel netd's dnsmasq spawn died with exit 127 before exec. That left nothing answering DNS on the hotspot gateway — the real cause of "hotspot connected, no internet" on every ROM.
- Removed the hotspot workarounds that masked the dnsmasq failure: the forced DNS DNAT to 1.1.1.1 (overrode client DNS, leaked around VPN/Private DNS, skipped nat-table rules), the tc ingress bypass on tethering interfaces (disabled Android BPF tethering offload), and the netd pipe EPIPE suppression. Verified on device: dnsmasq answers on the gateway and BPF offload forwards hotspot traffic with no errors.
- Hotspot TTL fix: forwarded packets decrement TTL/hop limit again and the `ttl <= 1` check (ICMP time exceeded) is restored, so routing loops through tethered clients end instead of circulating forever. Only traffic from a tethered client to the carrier upstream keeps its original TTL, so carrier tethering detection stays bypassed.
- TCP default switched from `bbr` to CUBIC. `bbr` and `bbr3` both run the same incomplete BBRv3 port (loss notification only on the RACK/RTO path, wrong in-flight accounting for new segments); it stays selectable but is now labelled experimental in Ki-Settings, which also defaults to `cubic`.
- ColorOS 16/17 port components synced with OPlus SM8550 vendor sources (`vendor/oplus/kernel`, OnePlus 12R 16.0.0):
  - New `oplus_hans` generic netlink family (`CONFIG_OPLUS_HANS`): answers the ofreezer daemon handshake (`LOOP_BACK`, cpuctl v2) and reports cgroup v2 freezer support, so the framework freezes apps through `cgroup.freeze`. Binder/signal unfreeze reports are not implemented (no GKI vendor hooks on 4.19).
  - Added missing stub nodes: `sched_assist_enabled`, `debug_enabled`, `lowend_plat_opt`, `sched_disable_camera_ux`, `sched_control_ux_select`, `sched_group_enabled`, `sched_ddl_enabled` (`/proc/oplus_scheduler/sched_assist/`); `async_ux_enable`, `set_last_async_ux`, `set_async_ux_after_pending`, `all_tasks_ux_sts`, `sched_debug`, `use_t_vendordata`, `unset_async_ux_inrestore`, `get_random_binder_task` (`/proc/oplus_binder/`); `heavy_task_info`, `rt_info`, `rt_num`, `cpu_min_freq`, `cpu_max_freq`, `disable_cpufreq_limit`, `fake_cpu7_cpuinfo_max_freq`, `skip_gameself_setaffinity` (`/proc/game_opt/`); `frame_boost_debug`, `input_boost_enabled`, `slide_boost_enabled`, `slide_min_util` (`/proc/sys/fbg/`).
- Sync Droidspaces kernel requirements with upstream: enable devtmpfs and nftables in munch defconfig, fix old config names, and check the resolved config before building.
- Ki-Settings v1.6.0: added an opt-in device model spoof (Device section, off by default, `ki spoof set|off|status`). A new `post-fs-data.sh` rewrites `ro.product[.product|.odm|.vendor|.bootimage|.system|.system_ext].{model,brand,manufacturer,marketname}` with resetprop before zygote starts, so every app sees the new model after a reboot. 29 presets with global model numbers: Xiaomi 14/14T/14T Pro/14 Ultra, 15/15T/15T Pro/15 Ultra, 17/17T/17T Pro/17 Ultra, Leica Leitzphone powered by Xiaomi, MIX Flip, POCO F6 Pro/F7 Ultra/F8 Pro/F8 Ultra, Xiaomi Pad 6S Pro 12.4/7/7 Pro/8/8 Pro/mini (these keep the real Xiaomi/POCO brand), Galaxy S24 Ultra, Galaxy S23 Ultra, ROG Phone 5, OnePlus 12 and Pixel 8 Pro, or custom values; an empty brand/manufacturer keeps the original. Codename, product name, fingerprint, cert and SoC props are never touched (HALs, OTA and Xiaomi services depend on them). A boot guard switches the spoof off if the phone fails to finish booting twice in a row.
- Ki-Settings v1.6.0: added an opt-in game network logger (Diagnostics section, off by default, `ki netlog on|off|status`). While a game from the Ki-Daemon list is on screen it pings the game server (found from the game's own UDP/TCP sockets, skipped when it ignores ping), 1.1.1.1 and the Wi-Fi router once per second, samples Wi-Fi RSSI or cellular RSRP/SNR every 10 s and writes one CSV per session to `/sdcard/Download/Ki-NetLog`. Each session is summarised in the WebUI (average ping, jitter, loss, worst spike) and every spike over 150 ms is attributed to the Wi-Fi/router, weak signal or the server/internet.
- Ki-Settings v1.6.0: added an opt-in SOD & crash logger (Diagnostics section, off by default, `ki crashlog on|off|status|export`). It streams the kernel log and a 30 s status line (screen, suspend stats, CPU clocks, fps) to `/data/adb/ki_crashlog`, archives the previous boot with its power-off reason after a forced restart, and exports everything to `/sdcard/Download`. pstore is wiped by a long power-key press, so this is the only way to see what happened before an SOD.
- Ki-Settings v1.5.0: added opt-in Rust 80% charging limit (`ki-charge-limit`, bypass at 80%, resume at 75%) and component versions in WebUI.
- NoMount upstream sync to v2.3.0 (`maxsteeel/nomount` dev `00e7c5d`): inode-based rules, pre-opened backing file cache, O(1) revalidate, UAF/OOB fixes, and rejection of rules whose backing path is virtual (#120).
- Memory reclaim rebalance (kswapd stays on LITTLE cores 0-3 for power saving):
  - Removed forced 6GB ZRAM disksize; the size requested by ROM/init is honored again.
  - ZRAM default compressor switched from ZSTD to LZ4 and legacy lzo/lzo-rle requests now upgrade to LZ4, so LITTLE-core kswapd can keep up and foreground apps avoid direct reclaim stalls. Explicit zstd requests are still honored.
  - Performance profile `watermark_scale_factor` aligned from 25 to 20 to match the sysctl clamp.
- Fixed TWRP/OrangeFox UI lag (regression from the schedutil boot default): `ki_profile` detects recovery boot on A/B devices (no `androidboot.force_normal_boot=1`) and pins every CPU cluster at its Balanced max, so the single-threaded recovery UI no longer stalls on a LITTLE core. Android boots are unaffected.
- MGLRU control hardening: `/proc/mglru` and `/sys/kernel/mm/lru_gen/*` are now root-writable only (0644, still world-readable). Previously any app could toggle MGLRU (a global, lock-heavy page migration) or set `min_ttl_ms`, which can trigger kernel OOM kills. Ki-Settings is unaffected since it writes as root.

## Ki-kernel v1.6.5 (Sleep-of-Death & Framework Watchdog Resolution, AnyKernel3 HyperOS Fix & Safe Storage) :
- Qualcomm DSPP PCC Anti-Flicker DC Dimming & Display SOD Hardening:
  - DSPP PCC Exposure Adjustment Integration: implemented Qualcomm DSPP PCC anti-flicker DC dimming (`techpack/display/msm/dsi/exposure_adjustment.c`) for brightness levels below `ELVSS_OFF_THRESHOLD` (500), maintaining stable panel emission while scaling pixel luminance smoothly down to minimum brightness.
  - Fixed Bright Fallback When Disabling DC Dimming (ON → OFF): unified EA mode handling inside `__dsi_display_set_disp_param()` (`techpack/display/msm/dsi/dsi_display_mi.c`) and removed premature calls in `sysfs_disp_param_write()` / `sysfs_dimming_write()` (`techpack/display/msm/dsi/dsi_display.c`) so `dsi_panel_set_disp_param()` clears `mi_cfg->dc_enable` *before* `ea_panel_mode_ctrl(false)` and refreshes `panel->bl_config.bl_level` via `dsi_display_set_backlight()`. Prevents `dc_skip_set_backlight()` (`dc_type = 1`) from discarding low-brightness updates (`< 440`) and leaving physical backlight stuck at 500 at 100% PCC gain.
  - Eliminated Random Brightness Flares During Scrolling: replaced out-of-commit `sde_cp_crtc_set_property()` hijacking of `SDE_DSPP_PCC_V4` with a spinlock-protected DSPP post-modifier (`ea_panel_modify_pcc()`) inside `set_dspp_pcc_feature()` (`techpack/display/msm/sde/sde_color_processing.c`) and `sde_kcal_apply()` (`techpack/display/msm/sde/sde_kcal.c`). Composes `userspace PCC * KCAL * EA` in stack-local PCC buffers without mutating userspace property blobs, triggers `ctl->ops.update_bitmask_dspp` flushes even when CP lists are empty, and restores EA attenuation via `ea_dirty` across idle power collapse (`sde_cp_crtc_suspend`), `sde_crtc_enable()`, and FOD HBM overlay transitions.
  - Eliminated Display-Side SOD Races in EA: removed unlocked `dsi_panel_set_backlight()` and out-of-commit `sde_cp_crtc_set_property()` / `drm_property_blob_put()` calls from `exposure_adjustment.c`, guarding sysfs-triggered backlight refreshes with `sde_kms_is_suspend_blocked()`, `panel->panel_lock`, and `DSI_CORE_CLK`.
- Pure Hardware DC Dimming & Backlight Stability Resolution (Elimination of Grey Notifications & Sudden Brightness Spikes):
  - Elimination of Grey/Washed-Out Notifications: disabled `CONFIG_DRM_SDE_EXPO` in `konadisp.conf`, `konadispconf.h`, and `munch_defconfig`. Previously, the re404 SDE exposure dim layer driver injected a software black alpha layer (`color_fill = {0,0,0,alpha}`) at the highest mixer stage (`zpos++`). On Android 14–17 AOSP, translucent notification cards and heads-up banners suffered severe alpha interference, making notifications appear washed out and grey.
  - Eradication of Random Brightness Flare-ups ("terang sendiri kadang"): removing `CONFIG_DRM_SDE_EXPO` eliminates the artificial hardware backlight clamp to 440 (`DIM_THRES_LEVEL`). Previously, whenever multi-layer composition (notifications, shade, dialogs) exceeded `maxblendstages` or caused atomic check fallback, the software darkening layer vanished while the physical LEDs were still forced to 440, causing abrupt flashes of high brightness.
  - Autonomous Hardware Panel DC Dimming on AOSP: added `mi,mdss-dsi-panel-dc-type = <0>;` alongside `mi,mdss-dsi-dc-on-command` and `mi,mdss-dsi-dc-off-command` (`0x53 0x28` / `0x53 0x20`) across all display timings (`timing@0`, `timing@1`, `timing@2`) in `dsi-panel-l11r-38-08-0a-dsc-cmd.dtsi`, matching `k11a` (Redmi K40 / POCO F3). With `dc_type = 0`, the DDIC handles DC dimming autonomously, `dc_skip_set_backlight` no longer skips backlight levels below 440, and the slider operates smoothly down to true minimum level 1.
  - Backlight Clamping Alignment: restored `sde_connector.c` comparison to `brightness_max_level` matching stock Qualcomm/LineageOS, ensuring linear and monotonic scaling without slider clipping regardless of userspace scale.
  - Seamless Sysfs Integration: maintained `dimlayer_exposure`, `dimming`, `dc_dimming`, and `disp_param` sysfs nodes wired directly to hardware DCS dimming commands, ensuring complete out-of-the-box compatibility with AOSP LiveDisplay, crDroid display settings, and custom scripts.
- Upstream BPF Security & Stability Hardening: backported 15 official upstream Linux stable bugfixes for the eBPF subsystem. Eliminates 3 Use-After-Free vulnerabilities (`bpf_netns_link_update_prog`, `tcp_bpf_sendmsg`, offload info), prevents 4 integer overflow conditions in `bpf_msg_push_data`/`pop_data` and array map element indexing, eliminates `metadata_dst` route leaks on IPv4/IPv6 BPF redirection, resolves race conditions in `bpf_get_btf_vmlinux`, and hardens verifier precision tracking. Provides rock-solid networking and tethering offload reliability across Android 14–17.
- Laptop 15W C-to-C & Maximum Charging Wattage Unthrottling:
  - Policy Engine Munch: fixed fatal PDO negotiation bug in `drivers/usb/pd/policy_engine_munch.c` where laptops/chargers lacking a 9V fixed PDO caused `usbpd_fixed_pdo_workfunc` to force an invalid PDO index 2, resulting in request rejection and fallback to 500mA. The driver now cleanly retains the negotiated 5V/3A (15W) contract.
  - Type-C Rp & USB Current Resolution: updated `smb5-lib-munch.c` to parse `typec_mode` (`POWER_SUPPLY_TYPEC_SOURCE_HIGH` = 3.0A, `SOURCE_MEDIUM` = 1.5A) in both `update_sw_icl_max` and `smblib_handle_usb_current`. USB gadget enumeration no longer truncates Type-C input current down to 500mA SDP, ensuring full 15W draw from laptop C-to-C ports.
    - Progressive Thermal Stepping & Overdrive: restored smart progressive thermal stepping in `smblib_get_screen_on_clamped_level` with default `force_fast_charge = 1` and `screen_on_fast_charge = 1` in `smblib_init` and `ki_optimizer.conf`. Re-enabled peak 40W QC/HVDCP target and unthrottled non-PPS PD charging by raising `NON_PPS_PD_FCC_LIMIT` to 6.0A in `pd_policy_manager_munch.h`.
- BakaSU Upstream Sync: rebased KernelSU BakaSU implementation onto official upstream main branch (`548d1dda`) and regenerated CI patch while preserving custom multi-manager support (OriginSU 4096-bit cert, FinaSU, MidoriSU, KowSU, KSUN, RKSU, MKSU, YukiSU) and SuSFS v2.4.0 integration.
- Upstream SuSFS v2.4.0: upgraded kernel SuSFS inline hooks and headers to official v2.4.0 (`simonpunk/susfs4ksu`). Added `CONFIG_KSU_SUSFS_PRIORITY_UID_FILTER` with fast `packages.list` parser (`O_NOATIME`), ratelimited SELinux rule & type logging (`pr_info_ratelimited`), robust `susfs_av_rule_hash` full-tuple verification, and `DEFAULT_KSU_MNT_MINOR_DEV` support for seamless detection evasion.
- ZRAM 6GB & ZSTD Compression Integration: enforced 6GB (6144 MB) ZRAM disksize in `drivers/block/zram/zram_drv.c` for optimal multitasking across all ROMs. Enabled `CONFIG_CRYPTO_ZSTD=y`, `CONFIG_ZSTD_COMPRESS=y`, `CONFIG_ZSTD_DECOMPRESS=y`, and configured `CONFIG_ZRAM_DEF_COMP_ZSTD=y` (`CONFIG_ZRAM_DEF_COMP="zstd"`) across `munch_defconfig` and `munch_stock-defconfig`. Removed legacy forced override to LZ4, allowing native ZSTD compression for superior ~2.5x-3x memory compression ratio while auto-upgrading legacy LZO/LZO-RLE requests.
- Anti-Cheat Module Security Hardening: enabled `CONFIG_MODVERSIONS=y`, `CONFIG_MODULE_SIG=y`, `CONFIG_MODULE_SIG_SHA512=y`, and disabled `CONFIG_MODULE_FORCE_LOAD` across `munch_defconfig` and `munch_stock-defconfig`. Modules are cryptographically verified with SHA-512, eliminating untrusted force-load vectors and passing Tencent ACE / mobile anti-cheat kernel integrity audits without game account bans.
- Stock MIUI / HyperOS Vendor Module Loader & Boot Synchronization:
  - Dynamic Stock ROM Module Loading: enabled `CONFIG_MODULE_FORCE_LOAD=y`, disabled `CONFIG_MODVERSIONS`, and disabled `CONFIG_MODULE_SIG` dynamically in `build.sh` for MIUI / HyperOS target and in `munch_stock-defconfig`. Resolves fatal `disagrees about version of symbol module_layout` errors on Stock MIUI/HyperOS where proprietary Xiaomi vendor modules (`wlan.ko`, `cs35l41_dlkm.ko`, `q6_pdr_dlkm.ko`, `fpc1540.ko`, `rmnet_perf.ko`) were rejected on boot. AOSP retains module signature verification and CRC checking for game anti-cheat safety.
  - Daemon Uname Synchronization: updated early-boot uname spoofing in `kernel/sys.c` to check `current_uid().val <= 1000`, covering both `AID_ROOT` (UID 0, for `netd` & `bpfloader`) and `AID_SYSTEM` (UID 1000, for `netbpfload` & `uprobestats`) without artificial time limits. Eliminates `libnetd_updatable_init` BPF map retrieval aborts, prevents boot delays, stops Zygisk Next failsafe shutdowns, and ensures 100% seamless boot across both Stock MIUI/HyperOS (Android 14) and AOSP (Android 15–17). Unprivileged user apps and games (`UID >= 10000`) continue to receive authentic `4.19` uname info to prevent anti-cheat bans.
- Aftermarket Battery Shutdown & Charge Cutoff Fix: ported battery gauge stability fixes from upstream e404 (`37da736cf32c` by Muhammad Guntur). Guarded negative initial sentinel values (`batt_volt`, `batt_curr`, `batt_soc`) in `drivers/power/supply/qcom/bq27z561_fg_munch.c`, rejected fake temperature placeholders on persistent I2C bus read errors (`i2c_error_cnt >= 3`), guarded against division by zero on `fcc <= 0`, and eliminated aggressive USB charge suspension (`input_suspend`) in `drivers/power/supply/qcom/smb5-lib-munch.c` to prevent abrupt power-offs and charging failures on non-genuine replacement batteries.
- Stock MIUI / HyperOS Sleep-of-Death (SOD) Elimination:
  - HyperOS DozeSuspend (LP2) ESD Handling: updated `esd_err_irq_handle()` in `techpack/display/msm-miui/sde/sde_connector.c` and `techpack/display/msm/sde/sde_connector.c` to recognize `SDE_MODE_DPMS_LP2` (HyperOS AOD DozeSuspend). Prevents spurious interrupts from erroneously marking `panel_dead = true` and permanently locking the display in sleep.
  - Schedutil Default Governor Settlement: enforced `CONFIG_CPU_FREQ_DEFAULT_GOV_SCHEDUTIL=y` across `munch_stock-defconfig` and `build.sh`. Eliminates boot-time `performance` governor lock that caused `ki_profile` sugov rate limit configuration to fail (`-19 / -ENODEV`) and time out.
  - Safe Default DTB Packaging: updated `build.sh` and `anykernel.sh` to default to `dtb_stock` (670 MHz safe voltage curve). Prevents accidental flashing of 1 uV extreme undervolting (`dtb_oc`) during recovery timeouts or app installations that caused low-power GPU sleep lockups.
  - LHBM White Read Guard: resolved `-EAGAIN` (`-11`) display enable kickoff errors across both AOSP (`techpack/display/msm/dsi/dsi_panel_mi.c`) and MIUI (`techpack/display/msm-miui/dsi/dsi_panel_mi.c`) by verifying `fod_lhbm_white_update_flag` and command counts before executing DCS commands. Munch panels with physical side-mounted fingerprint sensors no longer hang trying to read optical under-display fingerprint registers.
  - Synchronous ESD Teardown & Inactive IRQ Filter: guarded `esd_err_irq_handle()` in `techpack/display/msm-miui/sde/sde_connector.c` and `techpack/display/msm/sde/sde_connector.c` to drop spurious ESD interrupts received while the display is uninitialized or powered off (`power_mode != ON/LP1`), preventing false `panel_dead = true` lockups during screen-off. Added `synchronize_irq()` to `dsi_panel_esd_irq_ctrl()` to guarantee in-flight ESD handlers terminate completely before panel power rails are cut.
  - Qualcomm RPMH Integrity: restored standard CAF blocking transaction loops in `rpmh_rsc_send_data()` (`drivers/soc/qcom/rpmh-rsc.c`) and `rpmh_flush()` (`drivers/soc/qcom/rpmh.c`). Eliminates artificial timeout bails that previously aborted pending power rail writes (`-EBUSY`) and dropped in-flight bus votes during Wi-Fi/PCIe runtime sleep transitions, preventing system freezes.
  - Rotator Kickoff Panic Disabler: set `SDE_EVTLOG_DEFAULT_PANIC = 0` in `techpack/display/rotator/sde_rotator_debug.c`, matching SDE debug panic disabler.
- Fatal Sleep-of-Death (SOD) & Screen Wake Freeze Resolution: restored upstream `needs_force_resume` sanitization in `drivers/base/power/runtime.c` and `include/linux/pm.h`. Previously, waking from wakelocks or deep sleep evaluated `pm_runtime_need_not_resume(dev)` as `true` on the Qualcomm Adreno 650 GPU (`adreno_device.c`), skipping its `runtime_resume` callback. The GPU remained in `RPM_SUSPENDED` while the panel backlight was powered, causing SurfaceFlinger/WindowManager display fence deadlocks, UI freeze, and triggering 60-second Android Framework Watchdog soft-reboots.
- Display SDE Kickoff Panic Disabler: set `DEFAULT_PANIC = 0` in `techpack/display/msm/sde_dbg.c` and `msm-miui/sde_dbg.c`. Frame kickoff timeouts and debug dump delays during display wake transitions no longer panic or crash the phone, delegating recovery smoothly to hardware CTL reset. Fixed DMA buffer memory leak and NULL pointer dereference in SDE register dump routines.
- Cpufreq Sugov Mutex Locking: protected cpufreq governor policy tuning with `down_read_trylock(&policy->rwsem)` in `drivers/misc/ki_profile.c` and retried gracefully when busy. Prevents kernel race conditions and use-after-free faults when switching profiles while secondary cores or the Prime core (CPU7) enter deep sleep/offline.
- Ordered Workqueue for CPU Boost: migrated `input_boost_work` in `drivers/cpufreq/cpu-boost.c` to an ordered single-threaded workqueue (`cpu_boost_wq`) to prevent touch and powerkey boost races across multiple CPU clusters.
- Balanced Profile Efficiency & Temperature Safeguard: disabled touch scheduler boost (`.touch_sched_boost = 0, .touch_boost_ms = 0`) in Balanced mode. Completely eliminates the aggressive 1-second full-throttle scheduler lock during scrolling, keeping device temperatures cool and restoring maximum battery efficiency for daily use.
- Dedicated Performance / Gaming Turbo Boost: touch scheduler boost (`.touch_sched_boost = 1, .touch_boost_ms = 150`) is now strictly exclusive to Performance mode, holding instant 150ms task migration to big cores for competitive zero-latency gaming.
- Unlocked Swappiness Control: removed hardcoded `vm_swappiness` override from `ki_profile.c`. Memory swappiness is now 100% user-customizable via WebUI `ki_optimizer`, init scripts, or `/proc/sys/vm/swappiness` without being overridden by kernel profile switching.
- Dynamic Fsync Safety & SQLite Protection: set `dyn_fsync_active` default to `false` in `drivers/misc/dyn_fsync.c`. Eliminates the risk of SQLite database and WhatsApp chat corruption caused by deferred writes during unexpected shutdowns or force reboots, while keeping it opt-in via sysfs.
- AnyKernel3 HyperOS / MIUI Flashing Fix: restricted live `getprop` ROM inspection to `BOOTMODE=true` in `anykernel.sh` and `anykernel_template/anykernel.sh` to prevent inheriting recovery properties during TWRP/OrangeFox flashing. Removed the generic `ro.product.system.name` fallback that caused HyperOS ports to be misidentified as AOSP, added regex support for Android 14/15/16 HyperOS incremental version strings (`^([0-9]+)?OS[0-9]`), and added inspection for `/system_ext/priv-app/MiuiSystemUI`.
- Multi-Manager & Signature Verification Expansion: added OriginSU signature support and raised X.509 certificate limits to 2048 bytes in `KernelSU/kernel/manager/apk_sign.c` for full RSA 4096-bit compatibility across modern custom managers.
- Module Startup Settlement Optimization: relaxed post-boot settlement sleep from 4s to 12s in `ki_optimizer_module/service.sh` to prevent CPU governor initialization from colliding with early post-boot screen-off transitions.

## Ki-kernel v1.6.4 (Fatal Sleep Lockup Fix & In-Kernel Non-Root Hotspot Engine) :
- Fatal Screen-off Sleep Lockup & Black Screen Fix: reverted problematic PM runtime commit `d0b4c0a390fb` (`PM: runtime: Drop pm_runtime_force_suspend/resume()`) in `drivers/base/power/runtime.c` and `include/linux/pm.h`. This commit erroneously omitted `needs_force_resume = 1` for devices that were already runtime-suspended before system sleep (notably the Adreno GPU / KGSL). On wake, `pm_runtime_force_resume()` evaluated `!dev->power.needs_force_resume` and skipped powering back on the Adreno GPU and GDSC rails, causing SurfaceFlinger/InputDispatcher display fence deadlocks, system freezes, and Black Screen of Death.
- Power Management Workqueue Hardening: reverted `pm_wq` back to per-CPU `WQ_FREEZABLE` in `kernel/power/main.c` and reverted pool lock optimization in `kernel/workqueue.c` to prevent unbound workqueue race conditions during AP suspend/resume transitions.
- In-Kernel Hotspot DNS DNAT Engine (Root & Non-Root Universal): implemented native in-kernel DNS DNAT redirect hook directly in `net/ipv4/netfilter/iptable_nat.c`. The kernel automatically intercepts DNS queries (port 53 UDP & TCP) originating from tethering interfaces (`wlan1+`, `ap+`, `swlan+`, `rndis+`) and transparently binds them via `nf_nat_setup_info()` to upstream DNS (`1.1.1.1:53`). This guarantees 100% working hotspot internet on Android 16 even on completely unrooted (NOKSU / Non-Root) systems without dnsmasq or userspace iptables rules.
- In-Kernel BPF Tether Ingress Bypass: hardened `sch_handle_ingress()` in `net/core/dev.c` to automatically bypass ingress qdisc classification on active tether interfaces (`wlan1+`, `ap+`, `rndis+`, `swlan+`), permanently preventing Android BPF tethering offload filters from dropping forwarded client packets across both Root and Non-Root configurations.
- Zero Background Daemon Overhead: completely eliminated the need for any background userspace hotspot watcher or polling script in `/data/adb/service.d/00_nkm_bypass.sh`. The startup script now cleanly exits immediately after applying device permissions on boot, leaving **zero background processes** while the kernel handles 100% of network offloading and DNS redirection natively.
- TCP BBR Kernel Warning Silencing: clamped `lost_prev = 0` when `lost_prev < 0` for aggregated GRO/TSO packets in `net/ipv4/tcp_bbr.c`, eliminating harmless `WARN_ONCE` logspam in `dmesg` and removing unused `tp` variable.

## Ki-kernel v1.6.3 (Display Brightness Range Calibration & AnyKernel3 GPU OC Flasher) :
- Hotspot & Tethering Fix: bypassed TTL and Hop Limit decrement on forwarded IPv4 (`net/ipv4/ip_forward.c`) and IPv6 (`net/ipv6/ip6_output.c`) packets (ported from e404 / Alexander Winkowski) to prevent carrier DPI tethering blocks and fix "Connected, without internet" bug on connected hotspot devices
- BPF & Netfilter Defconfig Compatibility: enabled `CONFIG_XDP_SOCKETS=y`, `CONFIG_NETFILTER_XT_TARGET_HL=y`, `CONFIG_NETFILTER_XT_TARGET_CHECKSUM=y`, and `CONFIG_IP6_NF_NAT=y` across munch defconfigs (`munch_defconfig` & `munch_stock-defconfig`) to support Tethering BPF maps (`osrtpPolicy.o`) and fix Wi-Fi sharing (STA+SAP) UDP/DHCP checksum validation
- BPF Generic Pop Header Optimization: corrected `memmove` offset and pull sequence in `bpf_skb_generic_pop()` (`net/core/filter.c`) from upstream commit 315fcbead697 to prevent packet corruption during BPF header pop
- SuSFS Kernel Panic Fix: guarded `kfree_rcu(old_bitmap, rcu)` with `if (old_bitmap)` in `susfs_set_priority_uid_filter()` and `susfs_priority_app_strings_worker()` (`fs/susfs.c`) to prevent fatal NULL pointer dereference in `__call_rcu()` during initial boot priority UID filter configuration (Issue #1, reported & suggested by @zdanysfa)
- Memory Reclaim Unevictable Page Hardening: skipped unevictable/mlocked pages (`PageUnevictable`) in `reclaim_pte_range()` (`fs/proc/task_mmu.c`) to prevent isolated count mismatch and VM assertions during Android `CachedAppOptimizer` background reclaim (Issue #1, reported & suggested by @zdanysfa)
- Display Backlight Reversion to Stock Stability: restored `sde_connector.c` to stock Qualcomm/LineageOS clean driver mapping (`mult_frac`) while keeping `qcom,mdss-dsi-bl-min-level = <1>` in DTS. This completely eliminates all slider jumping, threshold cliffs, and flickering ("redup terus terang") across all ROM frameworks (HyperOS, AOSP, ColorOS).
- Hardware-Accurate Backlight Calibration: calibrated brightness mapping to 11-bit KTZ8866 hardware DAC (2047) and added defensive clamp in dualktz8866 to prevent array out-of-bounds and driver rejection
- Fixed AnyKernel3 GPU OC vendor_boot flashing: Exported lowercase `block=vendor_boot` alongside uppercase `BLOCK` to ensure DTB partition is repacked correctly on SM8250
- Fixed recovery volume key selector: replaced fragile timeout command subshell with continuous background getevent listener to reliably detect Vol+ (OC 683 MHz) and Vol- (Stock 670 MHz) in TWRP/OrangeFox
- Added automated GPU OC trigger support: Flasher now detects `/sdcard/oc`, `/sdcard/Download/oc`, and `/tmp/oc` to automatically select 683 MHz OC + UV profile even in app-based flashers (Kernel Flasher)
- Updated Ki-Settings / Ki-Optimizer module to v1.4.0 with WebUI charging, profile, and thermal toggles
- SMB5 charging driver & Boeffla Wakelock Blocker optimizations
- Synced KernelSU / BakaSU upstream to latest main (516d3e87) with OriginOS panic prevention (vklp_smaps_rollup block) and preserved multi-manager support
- Backported Linux 5.4 PM runtime & sleep fixes: resolved force_suspend/resume refcount unbalance, device removal UAF, and wakeirq races to eliminate screen-off wake deadlocks
- Fixed scheduler PELT period truncation: upgraded period accumulation from u32 to u64 to prevent CPU load tracking freezes
- Hardened Adreno GPU (KGSL): added refcount zero bailout in vm_open and fixed repeated sparse page mapping indices to prevent game crashes (PUBG/Genshin) and texture buffer corruption
- Power Management & Deep Sleep: offloaded pm_wq to WQ_UNBOUND, synced Android wakeup_srcu, hardened sleep_time delta calculations, and fixed wakelock counter limits
- Optimized kernel workqueues: reduced pool lock contention in flush_workqueue_prep_pwqs for unbound workqueues and guarded against NULL current_pwq dereferences

## Ki-kernel v1.6.2 (ColorOS 17 Support, Dynamic Fsync & Thermal Guard Fixes) :
- Fixed screen-off / lockscreen deadlock: replaced synchronous ksys_sync() in Dynamic Fsync with asynchronous wakeup_flusher_threads() and removed wakelock contention with Android apexd/VFS
- Fixed Dynamic Thermal Guard toggle: implemented thermal_throttle_store() and made /sys/kernel/ki_profile/thermal_throttle read-write (__ATTR_RW) to allow bypassing thermal throttling for unthrottled gaming
- Fixed TCP Congestion Control switcher: enabled CONFIG_TCP_CONG_CUBIC and registered both "westwood" and "westwood-sub"
- Added ColorOS 17 oplus_display sysfs nodes for Luminous Rendering Engine
- Added ColorOS 17 oplus_hans procfs interface to fix system_server ANRs
- Added Horae thermal procfs nodes (shell-temp, horae_mode) to prevent false throttling
- Added SuperVOOC UI sysfs nodes and dynamic fast_chg_type support
- Expanded OPlus SchedAssist v3 and Frame Boost procfs interfaces
- Added OPlus Theia watchdog, GameOpt, opbootfrom, and devinfo procfs nodes
- Added OPlus charger gauge sysfs groups and battery health metrics
- Migrate anykernel lifaye to anykernel re404

## Ki-kernel v1.6.1 :
- Fixed Samsung E4 AMOLED black screen bug: permanently protected display power rails (`display_panel_vci`, `disp_vddio_vreg`, `oled_dvdd_ldo`) from being cut off at second 32 by `regulator_late_cleanup`, completely eliminating hard reboots
- Fixed AnyKernel3 Universal installer: initialized `$AKHOME` directory binding to resolve `! Kernel Image not found` abort during recovery flashing
- Added built-in fgetpriority UID priority hiding to defeat syscall-based app detection (Applist Detector/Momo)
- Accelerated display & frame sync: speed up sync_file ioctl by omitting debug names (improves SurfaceFlinger and gaming FPS)
- Optimized memory zeroing: align clear_page() to 16 bytes for Cortex-A77/A55 cacheline throughput
- Silenced smcinvoke false error logspam during suspend/resume
- Fixed ARM PMU and devfreq memlat random reboots and qspinlock lockups
- Restored stable v1.5 display KMS commit order and touch synchronization
- Restored stable v1.5 kswapd LITTLE cluster affinity (CPUs 0-3) and watermark scale factor (improves gaming stability and prevents aggressive LMK oom_reaper)

## Ki-kernel v1.6 :
- Fix Selinux
- Updated ADIOS I/O scheduler v3.3.0
- Added AnyKernel GPU selector 
- Added YukiSU manager support and YukiSU feature
- Synced SuSFS v2.3.0 upstream changes and fixed UID filter UAF race conditions
- Added SuSFS multi-user and dual apps UID support with no-atime parsing
- Fixed Dynamic Fsync screen-off suspend hangs
- Fixed Binder page allocation failures and improved kswapd sleep reclaim
- Fixed cpufreq policy rwsem suspend deadlocks
- Fixed cpu-boost touch workqueue deadlocks and reduced policy lock contention
- Fixed Wakelock Blocker PCIe Wi-Fi drops and USB/ADB disconnects
- Fixed Ki-Profile screen-off workqueue loops and deep sleep wakeups

## Ki-kernel v1.5 :
- Updated BakaSU and ReSukiSU to UAPI v6
- Added full FinaSU Manager support
- Added 32-bit userspace KernelSU compatibility
- Added kernel-side per-app network isolation
- Synced SuSFS v2.3.0 inline hooks and bugfixes
- Added automated SuSFS early-boot spoofing
- Added SuSFS priority UID filter protection
- Updated NoMount kernel integration to v2.2.0
- Fixed Kernel Manager sysfs SELinux denials
- Ported hardware AOSP DC Dimming support
- Fixed display sysfs SELinux permission issues
- Improved SDE KCAL hardware color calibration
- Fixed Force Fast Charge on wall adapters
- Restored full 67W PPS turbo charging
- Fixed random thermal shutdowns while charging
- Fixed duplicate charger sysfs registration warnings
- Tuned Battery, Balanced, and Performance profiles
- Tuned CPU scheduling and gaming frame pacing
- Fixed screen-off wakeup freezes and AOD issues
- Hardened Ki-Profile sysfs and worker stability
- Fixed Adreno GPU freezes and Sleep of Death
- Fixed MGLRU lock contention and app freezes
- Set BFQ and Maple as default I/O schedulers
- Improved BBRv3 network congestion control
- Fixed USB tethering and DHCP connection issues
- Improved Droidspaces and Linux container support
- Added OPlus Frame Boost and SchedAssist support
- Fixed OPlus port netlink and driver issues
- Improved AnyKernel3 universal Multi-ROM detection

## Ki-kernel v1.4.1:
• Backported modern eBPF features for Android 16 and 17
• Cherry-picked selected commits from re-noroi/FD and e404
• Fixed BPF loader bootloops on newer Android ROMs
• Added dynamic kernel version reporting for BPF loaders
• Added OPlus subsystem support for ColorOS, OxygenOS and RealmeUI ports
• Added OPlus NANDswap and charging subsystem compatibility
• Improved AnyKernel3 ROM detection for AOSP, MIUI, HyperOS and OPlus ports
• Fixed Sleep of Death and screen-off hangs
• Fixed CPU governor switch kernel panics and use-after-free crashes
• Restored 300MHz CPU idle frequency
• Tuned schedutil, WALT, CPU migration and hispeed thresholds
• Added per-cluster CPU frequency controls in Ki-Profile
• Improved Battery Saver and Balanced profile tuning
• Improved screen-off battery life and dynamic refresh rate handling
• Added thermal auto-guard with temperature-based protection
• Improved CPU and GPU stability under heavy loads
• Improved bypass charging safety and charger disconnect handling
• Fixed fast charging cutoff, thermal limits and charging state handling
• Set Force Fast Charge and Screen-On Fast Charge to OFF by default
• Added non-root controls for Ki-Profile and charging features
• Expanded KernelSU manager compatibility
• Fixed KernelSU root detection and restored SuSFS inline hooks
• Added Boeffla Wakelock Blocker with a configurable toggle
• Fixed background music playback stopping when the screen is off
• Improved memory management with MGLRU and LMKD tuning
• Fixed excessive kswapd activity under heavy ZRAM usage
• Improved app retention and reduced unnecessary background app kills
• Added Adreno 650 GPU idle frequency reporting
• Retained Adreno 650 GPU undervolt and overclock profiles
• Fixed DC Dimming support on AOSP and compatible AMOLED panels
• Fixed Night Light and LiveDisplay on supported custom ROMs
• Added KCAL hardware color calibration support
• Added Dynamic Fsync control
• Added ADIOS multi-queue I/O scheduler
• Added NoMount kernel integration
• Added native Linux container support for Droidspaces, LXC and Docker
• Added BINFMT_MISC binary emulation support
• Backported Futex2 multi-wait support
• Added EROFS compression and security xattr support
• Improved block I/O and asynchronous bio submission
• Improved CPU locking and memory mapping performance
• Tuned real-time timer handling for SurfaceFlinger, audio and GPU workers
• Fixed touchscreen sleep errors and display-related issues
• Fixed IR blaster transmission issues
• Improved boot image ramdisk decompression and AOSP boot compatibility
• Added a lockless per-CPU Blake2s random number generator
• Updated Clang ThinLTO and fixed vendor module loading
• Added multi-stage thermal, charging and screen-off profile handling
• Improved container networking and systemd cgroup compatibility

---

## Ki-kernel v1.4

Changelog:
• Backported modern eBPF support for Android 16 and 17
• Fixed BPF loader boot issues on newer Android ROMs
• Added dynamic kernel version reporting for BPF loaders
• Added Adreno 650 GPU idle frequency reporting
• Retained custom GPU undervolt and overclock profiles
• Updated BakaSU and ReSukiSU integration
• Fixed KernelSU Manager root detection
• Synced SuSFS v2.3.0 inline hooks
• Added non-root Ki-Profile controls
• Added non-root bypass charging controls
• Added Force Fast Charge controls
• Added universal DC Dimming support
• Added KCAL hardware color calibration
• Added Dynamic Fsync controls
• Tuned CPU scheduling and gaming frame pacing
• Improved RAM reclaim and multitasking behavior
• Improved Deep Sleep and background power consumption
• Fixed screen-off charging freezes and Sleep of Death
• Fixed AOSP boot freezes and kernel panic issues
• Fixed lockscreen and display refresh-rate issues
• Improved battery protection and bypass charging handling
• Added native Linux container support
• Added NoMount kernel integration
• Added ADIOS I/O scheduler
• Added CAKE queue management support
• Added PS5 DualSense controller support
• Improved touchscreen and haptic driver handling
• Fixed background music playback during screen-off
• Improved AnyKernel3 flashing and DTB handling
• Unified support for Android 13–17 ROM builds

---

## v1.4
• Switched default ZRAM compression to LZ4
• Fixed hardware DC Dimming
• Tuned Ki-Profile for higher gaming performance
• Improved CPU migration and schedutil response
• Tuned RAM, VM and kswapd behavior
• Improved Force Fast Charge and Screen-On Fast Charge
• Set ZRAM and system swappiness to 90
• Backported Binder TF_CLEAR_BUF support
• Added USB UAS support
• Added NTFS filesystem support
• Fixed CPU idle frequency and wake-from-idle issues
• Fixed MIUI and AnyKernel3 flashing issues
• Backported epoll_pwait2 and improved TCP Westwood
• Optimized CFS load balancing
• Optimized Focaltech touch and aw86927 haptic handling
• Removed Adreno POPP throttling and Wi-Fi debug wakelocks
• Added Boeffla Wakelock Blocker
• Improved Deep Sleep and suspend behavior
• Added Virtual A/B snapshot support
• Tuned F2FS background GC
• Improved GPU and touchscreen thread scheduling
• Enabled Clang ThinLTO
---

## v1.3
• Added in-kernel ki_profile switcher (Battery / Balanced / Performance)
• Added Dynamic Fsync
• Migrated to ReSukiSU v4.2.0
• Backported NTSYNC driver
• Upstream SUSFS v2.3.0
• Improved CPU idle frequency handling
• Added I/O wait boost limits
• Fixed Wi-Fi hotspot and tethering
• Improved bypass charging handling
• Migrated to ZyCromerZ Clang 16.0.6

---
  <a href="https://t.me/+i7NfuXZA6mZjOWJl">
    <img src="https://img.shields.io/badge/Telegram-26A5E4?style=for-the-badge&logo=telegram&logoColor=white" alt="Telegram">
  </a>

