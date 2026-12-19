# crDroid device tree for the Motorola Signature (vantage)

| | |
|---|---|
| Device | Motorola Signature (2026) |
| Models | XT2603-1, XT2603-2, XT2603-3, XT2603-4 |
| Codename | vantage (stock product `vantage_g`) |
| SoC | Qualcomm SM8845 Snapdragon 8 Gen 5 (platform `canoe`) |
| Display | 1440 x 3200, 480 dpi |
| Stock base | A171SWVH.21-16-16-2, Android 17 |
| Kernel | 6.12, built from source with Kleaf |
| ROM | crDroid 17.0 (LineageOS 24.0 base) |
| Maintainer | Sato-goj |

**Status: work in progress, not yet build-tested on crDroid.**

## Origin and history

This tree is a fork of [moto-sm8845/android_device_motorola_vantage](https://github.com/moto-sm8845/android_device_motorola_vantage)
(branch `lineage-24.0-wip1`). All original commits and authorship are kept.

- Branch `lineage-24.0-wip1`: untouched copy of the upstream tree, for reference.
- Branch `17.0`: crDroid work, committed on top of tag `base/moto-sm8845/2026-12-19`.
- `git log base/moto-sm8845/2026-12-19..17.0` lists every crDroid-specific change.
  Each commit message explains what changed, why, the source it came from and how it was tested.

Decisions that span several commits or repositories are recorded in [docs/DECISIONS.md](docs/DECISIONS.md).

## Related repositories

| Path | Repository |
|---|---|
| device/motorola/sm8845-common | [Sato-goj/android_device_motorola_sm8845-common](https://github.com/Sato-goj/android_device_motorola_sm8845-common) |
| vendor/motorola/vantage | [Sato-goj/proprietary_vendor_motorola_vantage](https://github.com/Sato-goj/proprietary_vendor_motorola_vantage) |
| vendor/motorola/sm8845-common | [Sato-goj/proprietary_vendor_motorola_sm8845-common](https://github.com/Sato-goj/proprietary_vendor_motorola_sm8845-common) |
| kernel/platform/kernel-6.12/vendor/motorola/sm8845 | [Sato-goj/android_kernel_motorola_sm8845](https://github.com/Sato-goj/android_kernel_motorola_sm8845) |
| kernel/platform/kernel-6.12/vendor/motorola/sm8845-modules | [Sato-goj/android_kernel_motorola_sm8845-modules](https://github.com/Sato-goj/android_kernel_motorola_sm8845-modules) |
| kernel/platform/kernel-6.12/vendor/motorola/sm8845-devicetrees | [Sato-goj/android_kernel_motorola_sm8845-devicetrees](https://github.com/Sato-goj/android_kernel_motorola_sm8845-devicetrees) |
| hardware/motorola | [Sato-goj/android_hardware_motorola](https://github.com/Sato-goj/android_hardware_motorola) (crDroid 17.0 + MotoPerformance, see D-006) |

## Building (unofficial)

Until these repositories move to the crDroid organization, crDroid's roomservice will not fetch them
(it only accepts crdroidandroid, LineageOS and TheMuppets repositories), so use the local manifest:

```bash
repo init -u https://github.com/crdroidandroid/android.git -b 17.0 --git-lfs --no-clone-bundle
mkdir -p .repo/local_manifests
cp device/motorola/vantage/docs/local_manifests/vantage.xml .repo/local_manifests/   # after a first sync, or fetch it from GitHub
repo sync -c -j"$(nproc --all)" --force-sync --no-clone-bundle --no-tags
. build/envsetup.sh
brunch vantage
```

## Blobs

Proprietary files are extracted from the official XT2603-1 RETIN firmware
`A171SWVH.21-16-16-2` (all MD5 sums in its flashfile.xml verified) with LineageOS extract-utils:

```bash
cd device/motorola/vantage
./extract-files.py <path to the unzipped firmware folder>
```
