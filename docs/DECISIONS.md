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

## D-004: hardware/motorola comes from crDroid, missing pieces are picked from LineageOS

- Date: 2026-12-19
- Status: open, waiting for a fork of crdroidandroid/android_hardware_motorola
- Problem: sm8845-common uses parts of hardware/motorola that crDroid's 17.0 copy does not have but
  LineageOS lineage-24.0 does: `packages/MotoExtTelephony` (in PRODUCT_PACKAGES of common.mk),
  `interfaces/motorola/aidl` and `sensors/AlsFilterSubHal.cpp`. crDroid's copy has the crDroid-only
  `packages/MotoNrEnabler`. Both have `packages/MotoActions` (chop-chop and other gestures).
- Decision: keep the dependency on crDroid's repository, fork it, cherry-pick the LineageOS commits
  that add the missing pieces with `git cherry-pick -x`, and offer them to crDroid as a pull request.
- Rejected: pointing the dependency at LineageOS/android_hardware_motorola. roomservice would allow it
  (target path contains "hardware"), but crDroid Motorola devices would then disagree on one shared repo
  and MotoNrEnabler would be lost.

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

## D-006: Thermal profile installed as the default

- Date: 2026-12-19
- Status: open
- Observation: vantage `device.mk` installs `configs/thermal-engine-vantage-game-perf.conf` as
  `vendor/etc/thermal-engine-vantage.conf`, so the game-performance thermal profile is the everyday one.
- Concern: faster, but hotter and heavier on battery. crDroid's rules forbid changing stock hardware
  limits, so before an official release this must match stock behaviour or be justified.
- Next step: compare with the stock `thermal-engine-vantage.conf` from the A171SWVH.21-16-16-2 dump.

## D-007: Moto Camera next to Aperture

- Date: 2026-12-19
- Status: open
- Rule: crDroid requires its default camera, Aperture, to work. Stock ROM apps may be bundled, so Moto
  Camera is allowed in addition.
- Next step: identify the Moto Camera APK and the Motorola framework pieces it needs in the dump, and
  add them to `proprietary-files.txt` with the reason for each entry.
