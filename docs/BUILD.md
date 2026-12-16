# Pinned Armbian build baseline

**State:** the source pins, desktop profile, and guarded build entrypoint are committed. No image has been built from this recipe yet.

## Selected target

The initial stock desktop image profile uses:

| Input | Selection |
|---|---|
| Board | Orange Pi 5 Plus (`orangepi5-plus`) |
| Kernel branch | `vendor` |
| Userspace | Ubuntu 26.04 (`resolute`) |
| Desktop | KDE Plasma, minimal desktop tier |
| Armbian framework | `906a5aed259d29c20329a098445dbfe31d094e78` |
| Board definition SHA-256 | `207f793cadd8fc9812ca005d4e39f8ebf9befb1f25402f2da322215ccda9329e` |
| Vendor kernel source | `armbian/linux-rockchip` commit `ca8deded5f725d8079cbb1520d50a8765c49f7ab` |
| U-Boot source | `radxa/u-boot` commit `39cd993e5d6296635438e84f4576b3a9bf76f86e` |

Armbian's current Orange Pi 5 Plus catalog lists Ubuntu 26.04 KDE Plasma images on both current and vendor kernels. The vendor profile is selected here as the initial board-supported baseline; the kernel/MI50 compatibility question remains open. The board's vendor desktop hook adds the Panthor overlay for the RK3588 integrated GPU on modern releases. That is not an MI50 driver or a test of the external accelerator.

The framework commit sets the Orange Pi 5 Plus vendor profile to the Linux RK35xx family, kernel branch `rk-6.1-rkr7.2`, and Radxa U-Boot branch `next-dev-v2024.10`. The project lock replaces those moving branch names with immutable commit references. The override is deliberately located at `userpatches/config/sources/families/rk35xx.conf`, because the vendor board configuration sets `LINUXFAMILY=rk35xx`.

## Required framework checkout

Use an existing Armbian build-framework checkout at the exact locked revision. The wrapper does not clone, fetch, pull, checkout, reset, or otherwise change that checkout. It refuses an unexpected remote, revision, board definition, or any tracked/untracked working-tree changes. Prepare a separate clean checkout if your existing framework tree contains local work.

Run a non-building preflight first:

```bash
scripts/build-image.sh --check /path/to/armbian/build
```

Start the image build only after the preflight succeeds:

```bash
scripts/build-image.sh /path/to/armbian/build
```

The wrapper passes this repository's `userpatches/` directory through Armbian's `USERPATCHES_PATH` setting and invokes the `orange-pi-gaming` configuration. Armbian image output is written under the framework checkout's `output/images/` directory.

## What is and is not pinned

The Armbian framework, the selected vendor kernel source, and the selected U-Boot source are pinned to Git commit IDs. The board-definition checksum is checked as a guard against an unexpected framework tree.

This is a pinned source baseline, not a claim of bit-for-bit reproducible images. Distribution package repositories, package versions, build-host toolchains, some framework-downloaded tools, and other external artifacts still need a separately captured build manifest/SBOM and, where practical, immutable version or checksum pins.

### Desktop package definition boundary

The desktop package set is resolved by the separate `armbian-config` / `configng` desktop module during root-filesystem creation. The current upstream [KDE Plasma desktop definition](https://github.com/armbian/configng/blob/main/tools/modules/desktops/yaml/kde-plasma.yaml) lists Ubuntu `resolute` for `arm64` and `amd64`, and includes a `minimal` tier override. This confirms that the selected desktop combination is represented in the current upstream package definition; it does not pin the version of `armbian-config` or the YAML commit that a future image build will consume.

The `--check` preflight validates the pinned framework checkout and board metadata only. It does not install `armbian-config`, resolve APT packages, or test the desktop module. A real image build must confirm that the package repository supplies a compatible `armbian-config` version and that the complete Resolute/ARM64 KDE Plasma minimal package set resolves. Record the exact package versions and repository metadata in the build manifest before claiming reproducibility.

## Safety and qualification boundaries

- The wrapper only builds an image. It does not flash storage, write SPI/eMMC, change firmware settings, flash a GPU VBIOS, or alter power/clock settings.
- The current profile is a stock KDE Plasma Armbian base. It does not yet install MI50-specific kernel patches, firmware, ROCm/HIP, Vulkan packages, game launchers, emulators, or inference backends.
- Do not interpret the vendor kernel build, a successful image build, PCIe enumeration, AMDGPU binding, DRM render-node creation, Vulkan enumeration, KFD discovery, or `rocminfo` output as equivalent evidence. The project validation gates remain separate.
- Hardware qualification still requires the actual Orange Pi 5 Plus, exact M.2-to-OCuLink chain, external PSU, cooling arrangement, and exact Radeon-flashed MI50 variant.
- Review and redact the output of `scripts/collect-hardware-report.sh` before sharing it; hardware IDs and kernel logs can be identifying.

## Upstream references

- [Orange Pi 5 Plus Armbian catalog](https://armbian.com/boards/orangepi5-plus)
- [Armbian target switches](https://docs.armbian.com/build-framework/switches/target/)
- [Armbian desktop image switches](https://docs.armbian.com/build-framework/switches/image-type/)
- [Armbian user configurations and source-family overrides](https://docs.armbian.com/build-framework/user-configurations/)
- [Pinned Orange Pi 5 Plus board definition](https://github.com/armbian/build/blob/906a5aed259d29c20329a098445dbfe31d094e78/config/boards/orangepi5-plus.conf)
- [Pinned RK3588 source-family configuration](https://github.com/armbian/build/blob/906a5aed259d29c20329a098445dbfe31d094e78/config/sources/families/rockchip-rk3588.conf)
- [Pinned RK35xx vendor kernel configuration](https://github.com/armbian/build/blob/906a5aed259d29c20329a098445dbfe31d094e78/config/sources/families/include/rockchip_vendor_common.inc)
- [Pinned Linux RK35xx source commit](https://github.com/armbian/linux-rockchip/commit/ca8deded5f725d8079cbb1520d50a8765c49f7ab)
- [Pinned Radxa U-Boot source commit](https://github.com/radxa/u-boot/commit/39cd993e5d6296635438e84f4576b3a9bf76f86e)
- [Current KDE Plasma desktop package definition](https://github.com/armbian/configng/blob/main/tools/modules/desktops/yaml/kde-plasma.yaml)
