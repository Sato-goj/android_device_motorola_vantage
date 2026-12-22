# vantage crDroid 17.0: decision log

Git history is the record of *what* changed, line by line. This file records *why* for choices that
span several commits or repositories, which alternatives were rejected, and what is still open.
Newest entries at the bottom. Status is one of: decided, open, done.

---

## D-001: Base the port on the moto-sm8845 LineageOS 24.0 trees

- Date: 2026-12-19
- Status: decided
- Decision: fork moto-sm8845's vantage, sm8845-common, vendor and kernel repositories and add crDroid
  changes on top, instead of writing trees from scratch or adapting an older Motorola platform.
- Why:
  - They target this exact phone: `PRODUCT_MODEL := motorola signature`, codename vantage.
  - They pin the exact stock build we have: `motorola/vantage_g/vantage:17/A171SWVH.21-16-16-2/a6263-e6f3a9`.
  - crDroid 17.0 is based on lineage-24.0 (default revision in crdroidandroid/android 17.0 `default.xml`),
    the same base as the upstream `lineage-24.0-wip1` branch.
  - The kernel is already built from source (Kleaf, kernel 6.12), so no prebuilt kernel is needed.
- Rejected:
  - Writing trees from scratch: months of work for nothing the upstream trees lack.
  - Adapting LineageOS sm8750 Motorola trees: different SoC generation.
- Record: tag `base/moto-sm8845/2026-12-19` in every forked repository marks the starting commit.
  All upstream commits keep their original author.

## D-002: Blob source is the official XT2603-1 RETIN firmware A171SWVH.21-16-16-2

- Date: 2026-12-19
- Status: decided
- Decision: extract all blobs from the official firmware package
  `XT2603-1_VANTAGE_RETIN_17_A171SWVH.21-16-16-2_subsidy-DEFAULT_regulatory-DEFAULT_cid50_CFC`.
- Why: it is the same build the upstream tree was made from, so blob lists and fixups match. All 53
  files flashed by its `flashfile.xml` were checked against the MD5 sums in that file: no mismatch.
  Extracting from the package needs no bootloader unlock and is complete, unlike pulling from a phone.
- Tools: LineageOS `android_tools_extract-utils` and `android_prebuilts_extract-tools` (lineage-24.0),
  the same ones crDroid 17.0's manifest uses. crDroid's own extract-utils fork is stale (branch 14.0, 2023).

## D-003: crdroid.dependencies with crdroidandroid/ names; local manifest for unofficial builds

- Date: 2026-12-19, corrected 2026-12-20
- Status: done (commits "Rename lineage.dependencies to crdroid.dependencies", then "Name crDroid's
  organization in crdroid.dependencies", in vantage and sm8845-common)
- Decision: rename `lineage.dependencies` to `crdroid.dependencies` and write every repository as
  `crdroidandroid/<name>`, as official crDroid 17.0 trees do (cupid, Spacewar, benz).
- Why: crDroid's roomservice (crdroidandroid/android_vendor_crdroid 17.0, `build/tools/roomservice.py`)
  only reads `crdroid.dependencies` and runs it on every lunch. `fetch_dependencies()` passes each
  entry through `validate_repository()` before it looks at the manifest, and that rejects any name
  without crdroidandroid, LineageOS or TheMuppets in it. Unofficial builds use
  `docs/local_manifests/vantage.xml`; roomservice then finds every path in the manifest and syncs nothing.
- Correction: the first version kept bare names, on the reading that roomservice maps them to the
  crdroidandroid org. It does so only in `add_to_manifest()`, after validation, and with a remote
  called `crdroidandroid` that crDroid's manifest does not define (its remote is `crdroid`). With bare
  names every lunch printed "Unsupported repository org" and roomservice exited 1. lunch ignores that
  exit code, so builds were not affected, except scripts running under `set -e`.

## D-004: hardware/motorola comes from crDroid, unchanged

- Date: 2026-12-19
- Status: done (sm8845-common "Use crDroid's MotoNrEnabler package name"; vantage local manifest)
- Problem: the upstream trees were written against LineageOS lineage-24.0's hardware/motorola. Compared
  with crDroid 17.0's copy, LineageOS has three extra pieces:
  - `packages/MotoExtTelephony`: LineageOS's rename of `MotoNrEnabler` (6b0714b47e5a). crDroid still
    uses the old name. The rename touched only the module name, label and log tags. The one other
    LineageOS change crDroid lacks, 9b42387f9602 "Add legacy sim switching", is for early eSIM Motorola
    phones and is off unless `config_enableLegacySimSwitch` is overlaid, which these trees do not do.
  - `interfaces/motorola/aidl` (Motorola fingerprint AIDL V1 to V3): not referenced by the trees or blobs.
  - `sensors/AlsFilterSubHal.cpp` (ignores notification LED bleed on the light sensor): not used here.
  Both copies have `packages/MotoActions`, which provides chop-chop and the other Moto gestures.
- Decision: use crDroid's repository as-is and change the one PRODUCT_PACKAGES line in sm8845-common
  from `MotoExtTelephony` to `MotoNrEnabler`.
- Rejected:
  - Renaming the app in crDroid's shared repository: would break every other crDroid Motorola device
    that lists `MotoNrEnabler`.
  - Pointing the dependency at LineageOS/android_hardware_motorola: roomservice would allow it, but
    crDroid Motorola devices would then disagree on one shared repository.
  - Forking crDroid's repository for picks: nothing vantage uses is missing, so a fork adds upkeep only.
- Update (2026-12-19): D-006 adds a new package, MotoPerformance, to hardware/motorola. The repository
  is now forked to Sato-goj/android_hardware_motorola (branch 17.0 = crDroid 17.0 + our commits on
  top) and the local manifest points there. Nothing from LineageOS was picked; the decision above
  still holds for everything else. The fork is meant to go away once crDroid merges MotoPerformance.

## D-005: Remove the need for tree-patches

- Date: 2026-12-19
- Status: open; 0001 and 0002 removed 2026-12-22 (sm8845-common 5fa356c), 0003-0005 and 0007 remain
- Problem: sm8845-common ships seven hand-applied patches (`tree-patches/`). Patch 0001 edits
  `vendor/st` (LineageOS/android_vendor_st_opensource_keymaster, part of the crDroid manifest); the
  others edit generated vendor repositories and are lost on every extract-files run. crDroid's rules
  forbid altering sources or applying them through scripts.
- Direction: fix the module name clashes at the source, mostly by not declaring blobs as modules in
  `proprietary-files.txt` when a source-built module already installs the same path, so the vendor
  repositories come out clean from extract-files and `vendor/st` stays untouched.

## D-006: Thermal profiles: stock everyday default plus a user switch

- Date: 2026-12-19
- Status: done in code, not build-tested (vantage "Ship the stock everyday thermal profile";
  hardware/motorola "sepolicy: Add a property for the thermal-engine profile" and "MotoPerformance:
  Add a Motorola thermal profile switch"; sm8845-common "Switch thermal-engine profiles with
  MotoPerformance")
- Problem: upstream installed Motorola's game-performance profile as
  `vendor/etc/thermal-engine-vantage.conf`, the file thermal-engine-v2 uses all day. Asked for: best
  performance *and* battery life, with a choosable mode, built properly in hardware/motorola.
- What stock does (from the A171SWVH.21-16-16-2 dump):
  - thermal-engine-v2 loads `thermal-engine-<target>.conf` when `vendor.thermal.mode` is empty and
    `thermal-engine-<target>-<mode>.conf` otherwise; `init_thermal-engine-v2.rc` restarts it on every
    change.
  - Stock ships its own everyday `thermal-engine-vantage.conf`: CPU caps start at 40 C front temp, at
    1.90/1.86 GHz. The game-perf profile starts at 42 C and caps at 2.36/2.48 GHz.
  - Motorola's framework (`MotoSxfService` in services.jar) switches profiles by context through the
    `motosxf` daemon (`init.maxe.rc`: `vendor.motosxf.mode` -> `vendor.thermal.mode`). Its configs,
    `product/etc/app_opt_config-vantage.xml` and `game_opt_config-vantage.xml`, use: `gb` for games in
    normal mode, `game-perf` in perf mode, Battery Saver in powersave mode, `camera` while the camera
    is used, `fastc`/`wl` while fast/wireless charging, `perf` for heavy apps.
- Decision:
  - The everyday file is stock's own again.
  - New hardware/motorola package MotoPerformance (Settings > Battery and a Quick Settings tile):
    Battery / Balanced / Performance. Battery is Android's Battery Saver. A service picks the
    profile: camera open -> `camera`; Battery Saver -> stock default; game in front -> `gb`, or
    `game-perf` in Performance; wireless/fast charging -> `wl`/`fastc`; Performance -> `perf`;
    otherwise stock default. Games, camera and charging can each be turned off.
  - The app publishes a name in `sys.moto.thermal.mode` (Treble forbids a system app from setting a
    vendor property). sm8845-common's `init.mmi.rc` maps each known name to `vendor.thermal.mode`,
    one trigger per name, with SELinux matching stock's `vendor_mot_thermal_prop` rules.
- Why no kernel change: crDroid forbids changing stock CPU/GPU frequencies or voltages, and none is
  needed. thermal-engine applies its limits through the kernel's existing cooling devices, so every
  mode here is one of Motorola's own stock profiles.
- Rejected:
  - Keeping game-perf as the default: more heat and drain all day for no everyday gain.
  - Copying `${sys.moto.thermal.mode}` straight through: init refuses to expand an empty property
    (the default case), and any string would become part of a config path read by a root daemon.
  - Shipping Motorola's motosxf daemon: it needs Motorola's framework service to drive it.
  - Building the switch into MotoActions: it is the gestures app; a separate package lets other
    Motorola devices opt in, and keeps it reviewable for crDroid.
- To verify on device: `getprop sys.moto.thermal.mode` and `vendor.thermal.mode` while opening a game,
  the camera and a charger; thermal-engine's "Using ... config file" log after each switch; that
  `setprop vendor.thermal.mode ""` in init really clears it.
- Follow-up: Battery Saver only lowers CPU power if `powerhint.json` handles LOW_POWER (D-008).
- Imports (Dec 21, 2026): every stock profile starts with `import te/vsensors`, `te/mdm` and
  (most) `te/dsp`, which stock ships in `vendor/etc/te/`. The list did not have them, so no profile
  had `FRONT_TEMP`, `BACK_TEMP`, `SPK_TEMP`, the charge override/freeze sections or the modem and
  CDSP monitors. All three are now shipped byte for byte from stock. Upstream 589f63f ("Define the
  front and back virtual thermal sensors") hit the same gap but inlined two sensors into the
  game-perf copy this tree no longer has, using other sensors and weights than vantage's stock
  `vsensors` (msm/cam/wifi/pa1-therm 40/20/20/20 with a -4 C offset, where stock uses
  cam/mchg/quiet-therm 80/10/10). So that pick was skipped. All sensors the imports read exist as
  thermal zones in `alor-vantage-thermal-overlay.dtsi`.

## D-007: Moto Camera next to Aperture

- Date: 2026-12-19
- Status: open
- Rule: crDroid requires its default camera, Aperture, to work. Stock ROM apps may be bundled, so Moto
  Camera is allowed in addition.
- Next step: identify the Moto Camera APK and the Motorola framework pieces it needs in the dump, and
  add them to `proprietary-files.txt` with the reason for each entry.

## D-008: powerhint.json describes the wrong CPU layout

- Date: 2026-12-19, rewritten 2026-12-21
- Status: done in sm8845-common and vantage; needs a device test (see "Check on the device")
- Problem: sm8845-common `configs/powerhint.json` came from sm8550 (kalama, imported from taro in
  2024) and drives `cpu0`, `cpu3`, `cpu7` and `policy0/3/7`. This SoC (alor, SM8845) has two clusters:
  `policy0` = cpu0-5 and `policy6` = cpu6-7 (stock `init.kernel.post_boot-alor_default_6_2.sh`;
  thermal-engine also names only cpu-cluster0/1). So:
  - the "big cluster" nodes on `cpu3` write the same policy as the "little" nodes on `cpu0`, and the
    last write wins;
  - the `policy3`/`policy7` walt paths do not exist.
  - It has no LOW_POWER action, so Battery Saver (the Battery profile in D-006) does not reach the CPU.
- Found while rewriting it (worse than the layout):
  - Every node had `ResetOnInit`, so at boot libperfmgr wrote sm8550 defaults: policy0 min 672000 and
    729600 (both `cpu0` and `cpu3`; the result was 806400, stock 556800), policy6 min 998400 (resolved
    to 1017600, stock 806400), and walt rate limits 500/20000 us on policy0 (stock 0/0).
  - 18 nodes could never be written: `policy3`/`policy7`, `kgsl-3d0/devfreq/*` (this GPU is clocked by
    its GMU, kgsl registers a passive devfreq without sysfs), bwmon `24091000`/`240b6400` (alor:
    `31091000.qcom,bwmon-ddr`, `310b3400`/`310b7400.qcom,bwmon-llcc-gold/-prime`), `bus_dcvs/L3`
    (alor has DDR, LLCC and DDRQOS only), and `/proc/sys/walt/*` (no label the power HAL may write,
    so SELinux denies it). libperfmgr retries a failed write every 500 ms
    (`FileNode::Update`) and a failed `ResetOnInit` write never clears, so the HAL woke up twice a
    second from boot onwards, screen on or off.
  - `cpu.uclamp.latency_sensitive` is not read by WALT, so it did nothing here.
- Resolution: `configs/powerhint.json` is rewritten from the stock firmware and the kernel source.
  Every default equals what stock's `init.kernel.post_boot-alor_default_6_2.sh` (or the kernel)
  leaves in place, so a hint ending puts stock tuning back.

  | Hint | What it does | Source |
  |---|---|---|
  | LAUNCH (max 2 s) | policy0 min 2361600, policy6 min 2476800, top-app uclamp.min 50, DDR boost 3686000, LLCC boost 933000, GPU touch_wake | stock perf HAL launch boost 0x1081 type 1 (same floors, DDR via memlat, LLCC via bwmon-llcc-prime); uclamp is ours, it lets WALT place the launching app on the prime cores |
  | INTERACTION | WALT adaptive floors (level 1/low/high) policy0 1152000/1401600/1747200, policy6 806400/1152000/1248000, DDR boost 1353000 | stock scroll boost 0x1080 type 1. Stock has one table for 60 Hz and one for 90+ Hz; the HAL cannot see the refresh rate (the default peak is 120 Hz since 977f572 and the user can drop to 60 Hz), so each floor is the higher of the two. Stock's bwmon floor of 681000 rounds up to 1353000 |
  | LOW_POWER (Battery Saver) | caps policy0 1555200, policy6 1497600 | the knee of stock's power_profile (the next step costs about twice the mA per 100 MHz of the one before) and Motorola's own "gmg" game cap pair |
  | SUSTAINED_PERFORMANCE | caps policy0 1651200, policy6 1651200 | stock game profile 2, the highest one Motorola's normal game mode allows from 43 °C up to 48 °C |
  | EXPENSIVE_RENDERING | GPU floor 589 MHz via `kgsl-3d0/min_clock_mhz` | a level in both alor speed bins; restores to 195 (lowest) |

  LOW_POWER wins over SUSTAINED_PERFORMANCE when both are on. No node raises a maximum, so stock
  frequency limits and thermal-engine stay in charge. DDR/LLCC boost nodes have no `ResetOnInit`:
  the kernel holds `boost_freq` at max until post_boot lowers it, which keeps boot fast.
  Dropped on purpose: walt rate limits (stock 0/0), the always-on INTERACTIVE busy hysteresis,
  `sched_min_task_util_for_*`, bwmon hysteresis knobs, GPU force_clk/force_rail/idle_timer (stock
  uses none of these), and `sched_boost` (refcounted in WALT; writing 0 cancels the kernel's own boosts).
- SELinux: cpufreq, walt and bus_dcvs are `sysfs_devices_system_cpu`, `/dev/cpuctl` is `cgroup`; the
  LineageOS libperfmgr policy already allows both. New in sm8845-common: `hal_power_default` may
  read the `/sys/class/kgsl` link and read/write `vendor_sysfs_kgsl` files (min_clock_mhz,
  touch_wake). The per-process kgsl files are a separate type and stay closed.
- power_profile.xml: vantage's overlay came from rtwo (3+4+1 cores, 4600 mAh). Marc's 977f572
  re-derived it from the stock RRO (6+2 cores, 5200 mAh, stock radio/wifi/screen/camera numbers);
  the same values were derived independently here and matched. d095089 then moves the two screen
  items to the `screen.*.display0` names. This only changes battery-usage attribution, not scheduling.
- Post-boot: the tree's `init.qcom.post_boot.sh` only runs a fastrpc check on canoe; stock's
  `init.qti.kernel.rc` -> `init.kernel.post_boot-alor_default_6_2.sh` runs at boot_completed and owns
  the tuning. No conflict.
- Check on the device:
  `adb shell dumpsys android.hardware.power.IPower/default` (every node shows a value, none stuck),
  `adb logcat -b all | grep -i "failed to write"` (should be empty),
  `adb shell dmesg | grep avc | grep hal_power` (should be empty), and
  `cat /sys/devices/system/cpu/cpufreq/policy*/scaling_min_freq` at idle (556800 and 806400).
- Not done yet: the `/proc/sys/walt` busy-hysteresis boost stock uses during scroll and launch needs
  its own SELinux label first, and ADPF (hint sessions) needs an `AdpfConfig`. Both are separate changes.

## D-009: Blob extraction needs a fixed extract-utils

- Date: 2026-12-19
- Status: decided (local commit in tools/extract-utils, not pushed anywhere)
- Problem: extract-utils lineage-24.0 maps images with `ACCESS_READ | MAP_PRIVATE`, which in Python is
  `ACCESS_COPY`, a writable map. Linux refuses one larger than RAM plus swap, so on any machine with
  less than about 31 GB of RAM plus swap every partition of the 31 GB `super.img` fails with
  "Cannot allocate memory".
- Decision: map read-only and read headers with ctypes `from_buffer_copy()` (commit "extract_utils:
  Map images read-only instead of copy-on-write"). Carry it on the build server until it is offered
  to LineageOS.
- Also: extract-utils uses a *directory* source as its dump dir and deletes the containers it
  unpacks. Always extract from a copy of the firmware (the zip), never from the original folder.

## D-010: Audit of the forks against the A171SWVH.21-16-16-2 dump

- Date: 2026-12-20
- Status: done in code, not build-tested. Every fix is its own commit, so a failing one can be
  reverted alone.
- Scope: the Sato-goj forks as forked from moto-sm8845 lineage-24.0-wip1 (device vantage 83f4936,
  sm8845-common 62ddd37, vendor repos 5b44b02/1256bda, kernel sm8845 0e384d49, sm8845-modules
  fbde5c0487, sm8845-devicetrees cbd66146) compared with the stock folder built from the master
  zip. The devicetrees branch lineage-24.0 is 48 commits behind wip1, so wip1 stays the base.
- Vendor repos: all 4833 listed blobs match the stock files byte for byte (fixups aside). Nothing
  was stale; the gaps were blobs that were never listed (below).
- Fixed, by commit:
  - sm8845-common "Ship the alor post-boot and memory init scripts": SM8845 is alor (soc_id
    685/727); only the canoe post-boot scripts were shipped, so walt, core_ctl, bus_dcvs, s2idle
    and LPM deep idle were never set up. The zram fixup pointed at the wrong script.
  - sm8845-common "Enable the Thales StrongBox services on alor" and devicetrees "vantage: Add the
    ST54 eSE reset GPIO node" (GPIO 84, decoded from the stock dtbo; QCOM's QRD uses 101): the
    keymint-strongbox and weaver services were declared disabled and nothing enabled them.
  - sm8845-modules "st54spi_gpio: Build against kernel 6.12" and "Add a Kleaf build as
    stm_st54se_gpio", sm8845 "kleaf: Build the ST54 eSE GPIO module", sm8845-common "Load the ST54
    eSE GPIO module from vendor_dlkm".
  - sm8845-common fstab: mount odm (built but never mounted), drop f2fs whint_mode (gone in
    6.12), check persist, mount soccp firmware.
  - sm8845-common "Rebase ueventd.rc on stock vantage": the file was sm8550's.
  - sm8845-common "Use alor's CPU layout in charge-only mode": it configured a policy3 that does
    not exist here and left deep idle off.
  - sm8845-common "Use stock vantage's kernel command line options" (powersave + WALT midpoint
    at boot, as stock).
  - sm8845-common "Drop the dead libwfdservice audio.common fixup" (duplicate dict key).
  - vantage "Run the Goodix THP touch daemon": without odm_tsc and its libraries nothing turned
    the THP raw frames into touches.
  - vantage "Take the kernel repositories from their 17.0 branches" (local manifest).
  - Vendor repositories: proprietary_vendor_motorola_sm8845-common "Add the alor post-boot and
    memory init scripts", "Add the StrongBox enabler scripts" and "Remove the unlisted
    libjc_keymint-thales blob"; proprietary_vendor_motorola_vantage "Add the Goodix THP touch
    daemon and its libraries". Every new blob is byte-identical to stock, except the fixed-up
    init.kernel.post_boot-memory.sh. Each vendor commit pairs with one device commit, so a fix
    can be reverted on both sides without touching another.
- Commit messages: every commit of this audit has What / Why / Source / Tested / Revert if
  sections. "Revert if" names the symptom that points at the commit and the commits that must be
  reverted with it, so a revert message can quote the evidence.
- How the vendor repositories were updated, since a full regeneration does not reproduce them:
  - sm8845-common: `extract-files.py --only-common -n --skip-firmware -s <section>` for the two
    new sections only, then tree-patches 0002, 0005 and 0006. A full extraction needs the AOSP JDK
    (`prebuilts/jdk/jdk21`) for the WfdCommon.jar apktool fixup, which exists only in a full
    source tree.
  - vantage: full extraction (all blobs came out identical), then only the new module hunks
    were taken from the regenerated makefiles. Regenerating vantage's Android.bp brings back
    the V4 NDK prebuilts and drops a comment that tree-patch 0003 and earlier commits put there.
  - New files from Windows need `git update-index --chmod=+x` for vendor/bin (core.filemode is
    false there).
  - tools/vantage-stock make_dump.sh: partition trees are now copied and made writable instead of
    hard-linked. With hard links, extract-utils failed twice: it could not move system/system in
    the dump (EACCES), and the blobs it copied into the vendor repositories kept the read-only
    mode, so patchelf could not apply the fixups. Both runs were reverted with git; the stock
    files' contents were never written. One chmod in a first fix did reach the hard-linked stock
    firmware images (mode only); the stock folder was made read-only again and verify_stock.py
    passed on 2026-12-20.
- Open, not fixed in this round:
  - NFC. Stock loads stm_nfc_i2c.ko, an ST driver version 2.2.0.19 that reads `irq-gpios`,
    `reset-gpios` and `clkreq-gpios` and links against smcinvoke and pinctrl-msm. The only source
    here, sm8845-modules motorola/drivers/nfc/st21nfc (2.0.4), reads `st,irq_gpio` and friends and
    has no BUILD.bazel. Stock's NFC devicetree is QCOM's `qcom/nfc/st/alor-nfc-common-gpios.dtsi`
    unchanged (qupv3_se0_i2c, GPIOs 47/34/35, BOB1 nvmem cell). Next step: port a current
    st21nfc driver (for example Pixel's kernel/google-modules/nfc st21nfc.c), build it as
    stm_nfc_i2c, include that dtsi from alor-vantage-products-common-overlay.dtsi and list the
    module after the build proves it.
  - init.mmi.overlay.rc still has sm8550 paths (`soc:qcom,pmic_glink` where stock has
    `soc:pmic-glink`), so its factory tcmd chown/chmod lines miss. Rebase it on stock's file.
  - vendor_dlkm modules.load lists anc_fps_mmi, aw882xx_dlkm, cam_aw37004, goodix_fod_mmi and
    qpace_drv, which stock vantage does not load (they look like avr's); harmless. The first-stage
    list has 335 modules against stock's 120; it works, so it is left alone.
  - init.qcom.post_boot.sh differs from stock (its canoe case is stock's pineapple case). It does
    no CPU setup on canoe, so it does not fight the alor scripts; this answers D-008's question.
  - BOARD_AVB_ROLLBACK_INDEX is 37, stock's vbmeta has 10. No effect while the bootloader is
    unlocked; origin unknown.
  - Stock vbmeta also hashes pvmfw (protected VMs); ours does not.
  - Not compared yet: VINTF manifests, the prop files and power_profile.

## D-011: Audio core and effect HALs ship as stock blobs

- Date: 2026-12-22
- Status: decided, needs a device test
- Problem: the build had `audiohalservice.qti` but no core module for it to load, so the phone
  would have had no audio. The in-tree hardware/qcom-caf/sm8850/audio/primary-hal `hal/core`
  does not compile against Android 17's audio.core V4 AIDL (unhandled `acnMask` and
  `flushFromFrame` tags, missing `IModule::getFlushFromFrameSupport`, see upstream 5b90934).
- Decision: take upstream's picks that ship stock `libaudiocorehal.qti`, `libaudiocorehal.default`,
  `libaudioeffecthal.qti` and `libaudioserviceexampleimpl` (vendor 023238a, device 5b90934). They
  link audio.core V3, which is what the in-tree manifests declare, and they are Motorola's tuned
  builds, which serves goal 5.
- Rejected for now: patching primary-hal for V4. It is a crDroid/LineageOS source repo (D-005),
  and the port is real work. It stays on the list (HANDOFF "Next" item 7) as the way to build
  this HAL from source.
- Check on the device: speaker, earpiece, headset and Bluetooth audio play; `dumpsys media.audio_flinger`
  lists the primary module; no `libaudiocorehal` dlopen errors in logcat.

## D-012: StrongBox KeyMint, Weaver and the sensors MultiHAL are built from source

- Date: 2026-12-22
- Status: decided, needs a device test
- Before: stock prebuilts of the Thales StrongBox KeyMint, Weaver and the sensors MultiHAL replaced
  the source modules with `prefer: true`. The replaced source modules still emitted their init rc
  and VINTF rules as orphans, so the services got no rc (the open "weaver/strongbox rc/VINTF
  wiring" item), and the stock Weaver needed its own transport (`libjc_weaver_transport-moto`).
- Decision: take upstream's switch to the source builds (vendor 04d7df1, device e954f06):
  vendor/st/opensource/keymaster for KeyMint and Weaver, AOSP for the MultiHAL. This brings
  their own rc and manifests, and serves the build-from-source goal. Our transport rename and
  ese_weaver_thales fixup were dropped with it.
- vendor/st stays unpatched: the manifests are installed under vendor/st's own module names
  (sm8845-common 5fa356c), because no vendor tree ships a copy any more.
- Check on the device: `getprop vendor.ese.strongbox` is STM; a key attestation app reports
  StrongBox; setting a screen lock PIN survives a reboot (Weaver); `dumpsys sensorservice` lists
  every sensor, and chop-chop and twist still trigger.
