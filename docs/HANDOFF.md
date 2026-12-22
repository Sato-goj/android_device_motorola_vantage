# vantage crDroid 17.0: handoff

Read this first in a new working session. It records where the port stands, the
rules it follows, and what is next. Why individual choices were made is in
[DECISIONS.md](DECISIONS.md); how to test a build is in [TESTING.md](TESTING.md).

Last updated: 2026-12-22.

## The device and the goal

- Motorola Signature (2026), XT2603-1, 12 GB / 256 GB, codename **vantage**, SoC SM8845
  (alor, platform canoe), kernel 6.12 built from source with Kleaf.
- Stock firmware: XT2603-1 RETIN A171SWVH.21-16-16-2 (Android 17; vendor partition is Android 16,
  sdk 36).
- Target: crDroid 17.0 (based on LineageOS lineage-24.0), official maintainer status for GitHub
  user Sato-goj.
- Base: the moto-sm8845 LineageOS trees (Marc Bourgoin), branch `lineage-24.0-wip1` (devicetrees:
  `lineage-24.0`).

### The five goals every change is judged against

1. Best performance everywhere: camera, battery, gaming, audio, display, RAM, UI smoothness.
2. Privacy.
3. Balance: no battery cost for speed, no speed cost for battery.
4. Cherry-pick existing fixes and quality-of-life changes from GitHub, authorship kept.
5. As many proprietary features as possible: Dolby Atmos, spatial sound, Moto apps, Moto
   Camera, Moto Actions (chop-chop).

Stock is the baseline, not the target: improve where stock is poorly tuned, but within crDroid's
rules (no clocks above stock, no voltage changes).

### Rules

- SELinux enforcing. Policy is written from stock policy or real denials, scoped to the exact
  type and permission. No permissive domains, no blanket allows (the user's words: "sepolicy
  should be proper don't just blindly allow everything").
- Commit messages: What / Why / Source / Tested / Revert if. Picks use `git cherry-pick -x`, keep
  the original author, and add a `[Sato-goj: ...]` note when a conflict was resolved.
- Pushed `17.0` branches are never rewritten: fix forward with a revert or a new commit. Make a
  backup branch before any force-push.
- Push only to `origin` (the Sato-goj forks), never to `upstream` or `crdroid`. Every push round
  needs the user's go-ahead.
- Never use, store or repeat a password or token. Pushes go through Git Credential Manager, where
  the user signs in.
- Every tool download is approved by the user first (name, official source, version, size).
- Don't patch synced sources (crDroid rule, D-005); fix clashes in our own trees.
- The bootloader unlock wipes the phone. Never flash anything without the user saying so.

## Repositories

| Path in the source tree | GitHub (origin) | Upstream remote |
|---|---|---|
| device/motorola/vantage | Sato-goj/android_device_motorola_vantage | moto-sm8845, lineage-24.0-wip1 |
| device/motorola/sm8845-common | Sato-goj/android_device_motorola_sm8845-common | moto-sm8845, lineage-24.0-wip1 |
| vendor/motorola/vantage | Sato-goj/proprietary_vendor_motorola_vantage | moto-sm8845, lineage-24.0-wip1 |
| vendor/motorola/sm8845-common | Sato-goj/proprietary_vendor_motorola_sm8845-common | moto-sm8845, lineage-24.0-wip1 |
| kernel/platform/kernel-6.12/vendor/motorola/sm8845 | Sato-goj/android_kernel_motorola_sm8845 | moto-sm8845, lineage-24.0-wip1 |
| kernel/platform/kernel-6.12/vendor/motorola/sm8845-modules | Sato-goj/android_kernel_motorola_sm8845-modules | moto-sm8845, lineage-24.0-wip1 |
| kernel/platform/kernel-6.12/vendor/motorola/sm8845-devicetrees | Sato-goj/android_kernel_motorola_sm8845-devicetrees | moto-sm8845, lineage-24.0 |
| hardware/motorola | Sato-goj/android_hardware_motorola | crdroidandroid, 17.0 |

All use branch `17.0`. The kernel repos are partial clones (`--filter=blob:none`) with a sparse
checkout of `motorola/`, so read other files with `git show 17.0:<path>`.

`vendor/motorola/vantage` has a `.lfsconfig` pointing at lfs.undocumented.software; only
`*MotCamera4.apk` and `radio/*` are LFS-tracked. Don't push LFS objects there without checking.

## Where things are

- Windows PC: extraction and git only (16 GB RAM is too little to build).
  - `Downloads\XT2603-1_..._CFC.xml.zip`: master copy of the stock firmware. Everything stock is
    rebuilt from it.
  - `Downloads\XT2603-1_..._CFC.xml\`: the zip's 61 files plus `trees\` (the repositories above,
    laid out like a source tree, and `tools\`).
  - `trees\tools\vantage-stock\`: scripts that build and verify the read-only stock reference,
    and `dev\` with the checkers used on the trees (see below).
  - WSL Ubuntu 24.04, `~/stock/vantage_A171SWVH.21-16-16-2/`: read-only stock reference (every
    partition unpacked, SHA256SUMS). Rebuild it with `build_stock.sh` from the zip after a
    reinstall. Extraction tools only ever get a disposable dump from `make_dump.sh` or
    `dev/mkdump.py` in `~/work/`.
- Build server: `light@ServerHive`, source root `~/crd`.

## Building

Our repositories are plain `git clone -b 17.0` checkouts on the server, so update them with
`git pull`. Run `repo sync` only when the crDroid source itself should move forward.

```
cd ~/crd
for d in device/motorola/vantage device/motorola/sm8845-common vendor/motorola/vantage \
         vendor/motorola/sm8845-common kernel/platform/kernel-6.12/vendor/motorola/sm8845 \
         kernel/platform/kernel-6.12/vendor/motorola/sm8845-modules \
         kernel/platform/kernel-6.12/vendor/motorola/sm8845-devicetrees hardware/motorola; do
  git -C $d pull --ff-only; done
git -C vendor/st/opensource/keymaster status --short   # must print nothing (no tree patches);
                                                        # if it lists files: git -C vendor/st/opensource/keymaster checkout .
. build/envsetup.sh
brunch vantage 2>&1 | tee log.txt
```

When a build fails, rebuild with `-k` so every failing check shows in one run, and paste only the
error lines:

```
breakfast vantage && mka -k bacon 2>&1 | tee log.txt
grep -E "^FAILED:|error:|ERROR:" log.txt | head -40
```

## State on 2026-12-22

- A full build completed before the Dec 22 picks below. It was not flashed or boot-tested.
- These are committed locally on top of the pushed tips and still need a push:
  - device/motorola/sm8845-common: dbc6c66, 83267c7, 0281a18, 51940bc, d5c0d5f, 90ff3f6,
    da0cad1 (upstream picks), 5fa356c (ours: vendor/st manifests unpatched).
  - device/motorola/vantage: a24ff80, e3bae95, 7a8d028 (picks); this file and DECISIONS.md
    D-011/D-012.
  - vendor/motorola/sm8845-common: fd457b8, d818766, 874136e, 8c16576.
  - vendor/motorola/vantage: 16cb641.
  - kernel sm8845: 4a50adb26f3f. sm8845-modules: fa0dde31b5, cb94eab48f.
  - Each repo has a local `backup/17.0-pre-dec22-picks` branch at the pushed tip.
- Picks of the user's Dec 22 list that were not applied, and why:
  - vendor vantage dc534b0, d1fe263, 90db8b3: our 17b271f already ships byte-identical touch
    daemon files.
  - device vantage 2b0dcf5, aaed4e5, 4c2d4b1: our init.mmi.overlay.rc and proprietary-files.txt
    already have the same odm_tsc service, directory modes and soname fix. 160f73a was picked
    for the one missing piece, `ro.vendor.touch.tsa_name`, without which touch gives no input.
  - device sm8845-common 49fa553: device/motorola/vantage already has the full odm_tsc SELinux
    policy; a second copy would declare the same types twice.
- Conflicts kept ours where ours is stock-derived or better tested: powerhint.json (D-008),
  charge-only CPU block (stock values), eSE module name `stm_st54se_gpio` (stock name),
  libtinyxml2-v36 fixups. Details are in each pick's `[Sato-goj: ...]` note.
- Checks run on the result: ELF check of all 1038 prebuilts (0 page-size, 0 soname, 0 unresolved;
  2 known false positives), no duplicate property_contexts keys, file_contexts entries, genfs
  paths or type declarations, every proprietary-files entry present in its vendor repo.

## Next

In order. Each item lists what done looks like.

1. **Push** the commits above (needs the user's go-ahead), then build. Expect possible new
   check_vintf findings from target-level 202504 (90ff3f6): any HAL in a stock fragment below
   the 202504 minimum version needs its fragment dropped or replaced, not a matrix workaround.
2. **First boot test** with TESTING.md. Most likely failure points: touch (odm_tsc, tsa_name),
   audio (stock libaudiocorehal V3, D-011), StrongBox/Weaver (vendor/st, D-012), fingerprint
   (qfp-daemon, its domain comes from Qualcomm's sepolicy_vndr), video codecs
   (c2_manifest_vendor).
3. **Build from source audit**: run `tools/vantage-stock/find_source_replacements.py` on the
   server (it reads Android.bp files only), then swap blobs whose source module is equivalent,
   dropping the blob's VINTF fragment and init rc in the same change. Interface libraries (frozen
   AIDL/HIDL versions) first; Motorola-tuned HALs stay stock unless the source is proven equal.
   Known exceptions that must stay stock: libsensorndkbridge-moto (Motorola-only symbol),
   vendor.qti.hardware.bluetooth.audio-V2-ndk-moto (LHDC v5 types), libtinyxml2-v36 users,
   libaudiocorehal.* (D-011).
4. **SELinux still missing** for the ZUI power-off alarm service and Motorola audio radar2.
   Stock labels: `vendor.zuialarm.hardware.alarm.IAlarm/default` ->
   `hal_alarm_zui_aidl_service`, exec `hal_alarm_zui_default_exec`;
   `motorola.hardware.audio.radar2.IAudioRadar/default` -> `hal_audio_service`. Port only what
   stock grants. (The display panel service got its policy from upstream in 51940bc/dbc6c66.)
5. Moto Camera next to Aperture (D-007), Dolby Atmos and spatial audio, speaker tuning
   (libmt_spk_satc), qtiaudio flags.
6. Smaller items: the `/proc/sys/walt` busy-hysteresis label for the power HAL; ADPF; set each
   fork's default branch to 17.0 on GitHub; optional ListenSoundModel V2 if a feature needs it.
7. Later: port hardware/qcom-caf/sm8850/audio/primary-hal/hal/core to the V4 audio AIDL, so the
   audio core HAL can be built from source (D-011).

## Traps already hit

- extract-utils pointed at a firmware folder deletes files from it. Always extract from a
  disposable dump.
- A section run needs every file of that section in the dump. A vantage section run fails at the
  makefile step (no carriersettings_extractor), so edit Android.bp by hand. Regenerated
  makefiles bring back the strongbox/weaver/multihal entries that were removed on purpose.
- Two modules with the same install path clash in kati even if only one is in PRODUCT_PACKAGES.
  Rename the file (`src:dst;FIX_SONAME` plus `replace_needed`), not just the module.
- A source module replaced by a prefer:true prebuilt still gets make rules for its
  vintf_fragments and init_rc, so install stock's copy under another name.
- checkvintf rejects the same HAL instance declared twice (manifest.xml and a fragment), and
  every device HAL instance must appear in some framework compatibility matrix.
- Stock blobs built against Android 16's libtinyxml2 need hardware/lineage/compat's
  libtinyxml2-v36 (v34 is 4K-aligned and fails check_elf on a 16K page-size target).
- Upstream rewrites its history: pick by content with `-x`, never merge the branch.

## Tools (`trees/tools/vantage-stock/`)

| Script | Use |
|---|---|
| build_stock.sh, verify_stock.py, make_dump.sh, star.py, derive_super.py | Build and verify the read-only stock reference and dumps |
| audit_blobs.py | Compare a vendor tree with the stock dump |
| find_source_replacements.py | List blobs a source module could build (run on the server) |
| dev/check_elf_all.py | Soong check_elf_file over every prebuilt (`COMPAT_LIBS=dev/compatlibs`) |
| dev/vintf_dupes.py | Same HAL instance declared twice across manifests and fragments |
| dev/check_installs.py | Two modules writing one install path |
| dev/check_pc_dupes.py, dev/check_fc_dupes.py | Duplicate property_contexts / file_contexts entries |
| dev/bpmerge.py, dev/bpdrop.py, dev/vcheck.sh | 3-way merge of generated Android.bp/mk during picks, module drop, makefile consistency |
| dev/mkdump.py | sha256-checked section dump from the stock partitions |
