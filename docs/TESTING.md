# Testing a build, and backing out a change that breaks it

Every fix is a single commit on the `17.0` branches, so a change that breaks the build or the phone
can be found and reverted alone. Never rewrite pushed history to do that: revert, so the record of
what was tried and why stays in git.

## 1. Build

On the build server, with the local manifest from `docs/local_manifests/vantage.xml`:

```bash
repo sync -c -j"$(nproc --all)" --force-sync --no-clone-bundle --no-tags
. build/envsetup.sh
brunch vantage 2>&1 | tee ~/build-vantage.log
```

If the build fails, the first error in the log names the file. Match it to a commit with
`git log --oneline -- <file>` in that repository, then see section 4.

Kernel modules: the kernel build must produce `stm_st54se_gpio.ko`. If it is missing, the build
stops when `vendor_dlkm` is packed, because `modules.load` lists it.

## 2. Before the first flash

- The phone must run stock A171SWVH.21-16-16-2 on both slots, because the blobs come from it.
- Unlocking the bootloader erases the phone. Back up first.
- Keep the stock firmware zip at hand to return to stock with its `flashfile.xml`.

## 3. Checks after boot

Run them over `adb shell`. Each check names the commit it covers.

| Check | Expected | Commit (repository) |
|---|---|---|
| `getenforce` | `Enforcing` | all |
| `cat /proc/cmdline` | has `cpufreq.default_governor=powersave` and `sched_walt.midpoint_freq=2500000` | Use stock vantage's kernel command line options (sm8845-common) |
| `getprop vendor.post_boot.parsed` | `1` | Ship the alor post-boot and memory init scripts (sm8845-common) |
| `cat /sys/devices/system/cpu/cpufreq/policy{0,6}/scaling_governor` | `walt` twice | same |
| `cat /sys/devices/system/cpu/cpufreq/policy{0,6}/scaling_min_freq` | stock minimums, **not** 2.5 GHz (the boot-time pin must be gone) | cmdline + post-boot |
| `cat /sys/module/qcom_lpm/parameters/sleep_disabled` | `N` | post-boot |
| `swapon -s` | one zram device | post-boot (zram fixup) |
| `mount \| grep -e ' /odm ' -e soccp -e persist` | odm (erofs), /vendor/soccp_firmware (vfat), /mnt/vendor/persist | fstab commits (sm8845-common) |
| `dmesg \| grep -i soccp` | firmware loaded, no "failed to load" | soccp mount + ueventd rebase |
| touch the screen | it works | Run the Goodix THP touch daemon (vantage) |
| `pidof odm_tsc`; `ls -l /dev/thp /dev/input_agent` | a pid; `system system` owners | touch daemon + ueventd rebase |
| `ls /proc/device-tree/soc/st54spi_gpio; lsmod \| grep st54` | node present, module loaded | eSE commits (kernel, devicetrees, sm8845-common) |
| `getprop vendor.ese.strongbox` | `STM` | Enable the Thales StrongBox services on alor |
| `getprop \| grep -i -e strongbox -e weaver` | the Thales services `running` | same |
| Power off with the charger in | charging screen, phone stays cool | Use alor's CPU layout in charge-only mode |

Also collect the denials of every boot. Fix them in sepolicy; never switch to permissive:

```bash
adb shell dmesg | grep 'avc: denied' > dmesg-avc.txt
adb logcat -b all -d | grep 'avc: denied' > logcat-avc.txt
```

## 4. When something fails

1. **Bootloop or stuck at the logo.** After the next boot (from recovery if needed), read the
   last kernel log. The command line keeps it uncompressed (`pstore.compress=none`):
   `adb shell cat /sys/fs/pstore/console-ramoops-0`. The most likely commits, in order:
   - fstab "Mount odm": first-stage mount fails if odm is missing from the super image.
   - "Mount the soccp firmware partition"
   - the kernel command line
   - the ueventd rebase
2. **Find the commit.** Match the symptom to the table above, then read the commit's message:
   its "Revert if" section names the symptom that points at it and the commits that go with it.
   Otherwise bisect inside the repository, using the `17.0` commits since the last good build.
3. **Revert it** in the repository the commit lives in, rebuild, and push the revert:

   ```bash
   git -C device/motorola/sm8845-common revert <commit>
   ```

   The revert message must say what failed and how (the log line), and which "Revert if"
   condition it met, so the next attempt starts from that.
4. **Record the result.** Add the result to D-010 in `docs/DECISIONS.md`, then fix the change
   and send it as a new commit.

Commits that belong together must be reverted together:

- eSE: the sm8845-modules `st54spi_gpio` commits, sm8845 "kleaf: Build the ST54 eSE GPIO
  module" and sm8845-common "Load the ST54 eSE GPIO module from vendor_dlkm". If only the module
  list is reverted, nothing breaks; if only the kernel side is, `vendor_dlkm` packing fails.
- Kernel command line and post-boot scripts: with `powersave` + midpoint on the command line,
  the CPUs stay pinned at 2.5 GHz until the post-boot script starts walt. Do not keep the command
  line change without the post-boot scripts.
- Touch: the vantage touch commit and the vendor/motorola/vantage blob commit that adds `odm_tsc`
  and its libraries.
- Post-boot scripts: the sm8845-common device commit and proprietary_vendor_motorola_sm8845-common
  "Add the alor post-boot and memory init scripts".
- StrongBox: the sm8845-common device commit and proprietary_vendor_motorola_sm8845-common
  "Add the StrongBox enabler scripts". **Remove the screen lock before flashing a build without
  them**: once weaver runs, Android keeps the screen-lock secret through it, and without weaver
  the phone may not accept the PIN and need a data wipe. The same applies to the eSE devicetree
  node, which these services need.
