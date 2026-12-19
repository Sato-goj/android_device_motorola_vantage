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

## D-003: crdroid.dependencies with bare names; local manifest for unofficial builds

- Date: 2026-12-19
- Status: done (commits "Rename lineage.dependencies to crdroid.dependencies" in vantage and sm8845-common)
- Decision: rename `lineage.dependencies` to `crdroid.dependencies` and keep bare repository names.
- Why: crDroid's roomservice (crdroidandroid/android_vendor_crdroid 17.0, `build/tools/roomservice.py`)
  only reads `crdroid.dependencies`, maps bare names to the crdroidandroid org, and rejects any
  repository outside crdroidandroid, LineageOS and TheMuppets. Bare names are therefore correct for the
  official future, and unofficial builds use `docs/local_manifests/vantage.xml` instead.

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
- Status: open, analysis after re-extracting the vendor repositories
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

## D-007: Moto Camera next to Aperture

- Date: 2026-12-19
- Status: open
- Rule: crDroid requires its default camera, Aperture, to work. Stock ROM apps may be bundled, so Moto
  Camera is allowed in addition.
- Next step: identify the Moto Camera APK and the Motorola framework pieces it needs in the dump, and
  add them to `proprietary-files.txt` with the reason for each entry.

## D-008: powerhint.json describes the wrong CPU layout

- Date: 2026-12-19
- Status: open
- Problem: sm8845-common `configs/powerhint.json` came from sm8550 (kalama, imported from taro in
  2024) and drives `cpu0`, `cpu3`, `cpu7` and `policy0/3/7`. This SoC (alor, SM8845) has two clusters:
  `policy0` = cpu0-5 and `policy6` = cpu6-7 (stock `init.kernel.post_boot-alor_default_6_2.sh`;
  thermal-engine also names only cpu-cluster0/1). So:
  - the "big cluster" nodes on `cpu3` write the same policy as the "little" nodes on `cpu0`, and the
    last write wins;
  - the `policy3`/`policy7` walt paths do not exist.
  - It has no LOW_POWER action, so Battery Saver (the Battery profile in D-006) does not reach the CPU.
- Next step: rewrite the CPU nodes for policy0/policy6 using stock values (post_boot scripts, the
  perf HAL configs in `vendor/etc/perf`, and Motorola's own cap pairs in `game_opt_config-vantage.xml`).
  Add a LOW_POWER action within stock frequencies. Check whether the tree's
  `init.qcom.post_boot.sh` (an old msm_thermal script) should give way to stock's
  `init.kernel.post_boot-alor*.sh`.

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
