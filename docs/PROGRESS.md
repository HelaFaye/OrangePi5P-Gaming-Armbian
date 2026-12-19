# Progress

## 2026-12-15 — Initial repository audit

- GitHub contents API reported the repository empty.
- Branch search returned no branches.
- Commit search returned no commits.
- Repository code search returned no files.
- No existing `AGENTS.md`, Armbian configuration, scripts, patches, workflows, or test suite were available to inspect.
- Added repository engineering instructions and a documentation-only baseline.
- Added `scripts/collect-hardware-report.sh`, a read-only collector for PCIe configuration, BAR/resource data, negotiated link properties, driver binding, kernel logs, boot arguments, kernel config, and device-tree identity. It does not flash firmware or change system settings.
- The diagnostic script has not yet been run on the target board; its output is expected to be reviewed and redacted before sharing.
- No image build scripts or kernel patches have been made.
- No image has been built and no physical hardware test has been performed.

### Initial findings

- The proposed target combines an RK3588 PCIe root complex and a server-class MI50 accelerator. Enumeration, BAR assignment, DMA, and stable link operation are separate feasibility gates.
- AMD's published accelerator specification material identifies MI50-class boards as high-power PCIe add-in cards; the exact board variant and cooling/power envelope must be recorded rather than assumed.
- AMD's public MI50 driver download page surfaced x86-64 Linux driver packages. This does not establish official ROCm support for the proposed AArch64 host.
- A community report documents ARM64 KFD queue-creation failures even after GPU discovery and allocation on another AMD GPU/platform. This is not proof of an MI50 failure, but it demonstrates why discovery alone is not compute qualification.
- A Radeon-flashed MI50 is not a single uniform configuration. Firmware, board revision, memory configuration, display capability, and power limits need exact identification before enabling display or tuning assumptions.

### Evidence references

- AMD accelerator specifications: https://www.amd.com/en/products/specifications/accelerators.html
- AMD MI50 driver downloads: https://www.amd.com/en/support/downloads/previous-drivers.html/accelerators/instinct/instinct-mi-series/instinct-mi50.html
- Linux Rockchip DesignWare PCIe host/endpoint implementation: https://github.com/torvalds/linux/blob/master/drivers/pci/controller/dwc/pcie-dw-rockchip.c
- Armbian Orange Pi 5 board configuration (related RK3588 family reference; verify the Plus-specific configuration before implementation): https://github.com/armbian/build/tree/main/config/boards
- Community ARM64 KFD queue report (anecdotal, not an authoritative support statement): https://github.com/ROCm/ROCm/issues/5818

These references are leads for further validation, not proof that the target combination works.


## 2026-12-15 — CI foundation

- Added `.github/workflows/ci.yml`: ShellCheck, Bash syntax, both script test suites, workflow linting, and a live upstream Armbian board metadata check.
- Script lint and syntax checks passed on both `ubuntu-24.04` (x64) and `ubuntu-24.04-arm` (native ARM64). These runners test host-architecture portability only; they are not RK3588 or MI50 hardware tests.
- The workflow linter passed.
- The live Armbian board-metadata check passed against the upstream Orange Pi 5 Plus definition. The board definition confirms `BOARD_NAME="Orange Pi 5+"`, the RK3588 family, the expected Plus DTB, and a `vendor` kernel target.
- The first collector smoke-test attempt failed because scripts created via the GitHub contents API are stored without executable mode. The tests were corrected to invoke scripts through `bash`; the subsequent complete CI run passed.
- No full Armbian image build has been added to standard GitHub runners: their available storage is substantially below the Armbian framework's documented build-space requirement. A reproducible large-runner build remains a later step after the framework and desktop release are pinned.
- Current Armbian board download catalog shows vendor-kernel images based on Debian 13 (Trixie) and Ubuntu 26.04 (Resolute), including KDE Plasma desktop. The old Noble handoff assumption should be revisited before writing the build config.


### Verified CI run

- Workflow run #8 (`49717556678`) completed successfully for project commit `937edbec0b1714a7bcf6a481344f823d84ae913d`.
- All four jobs passed: x64 shell checks/tests, native ARM64 shell checks/tests, actionlint, and live Armbian board-metadata validation.
- The Armbian metadata job fetched and validated framework commit `906a5aed259d29c20329a098445dbfe31d094e78`.
- Both architecture jobs passed the collector output/permission smoke test and the board-validator positive/negative tests.
- The result is host CI evidence only, not a board boot, PCIe, AMDGPU, Vulkan, KFD, or MI50 compute test.

### Current Armbian references

- Board and image catalog: https://armbian.com/boards/orangepi5-plus
- Exact board config validated by CI: https://github.com/armbian/build/blob/906a5aed259d29c20329a098445dbfe31d094e78/config/boards/orangepi5-plus.conf
- GitHub-hosted runner specifications: https://docs.github.com/en/actions/reference/runners/github-hosted-runners

## 2026-12-16 — Pinned stock Armbian build baseline

- Audited the repository instructions, documentation, source tree, recent commits, pull requests, issues, and current GitHub Actions state. No open issues or pull requests existed at the start of this work.
- Confirmed the Orange Pi 5 Plus board definition at Armbian framework commit `906a5aed259d29c20329a098445dbfe31d094e78`; its vendor profile selects `LINUXFAMILY=rk35xx`.
- Added a pinned stock desktop profile: Orange Pi 5 Plus, vendor kernel, Ubuntu 26.04 Resolute, and KDE Plasma minimal tier.
- Pinned the Armbian framework, RK35xx Linux source, and Radxa U-Boot source to immutable commit IDs. Added a board-definition SHA-256 guard.
- Added the vendor source override at `userpatches/config/sources/families/rk35xx.conf`, matching the actual family selected by the Orange Pi 5 Plus vendor configuration.
- Added `scripts/build-image.sh`. It requires an existing clean Armbian checkout at the locked commit and validates its origin and board-definition checksum. Its `--check` mode performs preflight only; it does not clone, fetch, pull, reset, or change the supplied checkout.
- Added profile/source-override smoke tests, a dedicated GitHub Actions workflow, and the initial build instructions in `docs/BUILD.md`.
- Local validation passed: Bash syntax checks and `bash tests/test-build-image.sh`.
- Verified that the current upstream `armbian/configng` KDE Plasma definition lists Ubuntu Resolute for `arm64` and `amd64` and defines a minimal tier. This package-definition source is consumed separately through `armbian-config`; its version/YAML revision is not pinned by the framework lock, and actual APT/package resolution still requires a real image build.
- GitHub Actions passed for PR #1 commit `d47a6160153ad67b99feaf6fd2f63d1f030d4e16`: the dedicated pinned-profile workflow and all four existing CI jobs (x64 shell tests, native ARM64 shell tests, workflow lint, and live Armbian board metadata validation).
- PR #1 is open for review: https://github.com/HelaFaye/OrangePi5P-Gaming-Armbian/pull/1
- No Armbian image was built in this work. No Orange Pi 5 Plus/MI50 hardware test was performed. PCIe resource assignment, AMDGPU binding, DRM, Vulkan, KFD/ROCm, power, cooling, and application qualification remain open.
- The RK3588 vendor desktop's Panthor overlay concerns the integrated RK3588 GPU; it is not MI50 support or evidence about the external accelerator.


## 2026-12-16 — AMDGPU/KFD kernel configuration audit

- Audited the exact pinned Armbian vendor kernel configuration `linux-rk35xx-vendor.config` and the pinned `armbian/linux-rockchip` source at `ca8deded5f725d8079cbb1520d50a8765c49f7ab`.
- Found that the stock vendor config includes generic DRM, the RK3588 DesignWare/Rockchip PCIe host drivers, ARM SMMU v3, and CMA, but omits `CONFIG_DRM_AMDGPU` and `CONFIG_HSA_AMD`.
- Confirmed the pinned kernel source contains AMDGPU Vega 20 device IDs (gfx906) and KFD's Kconfig permits ARM64. This establishes source-code presence and Kconfig eligibility only, not successful AArch64 compilation or hardware support.
- Confirmed that the Rockchip PCIe host Kconfig depends on `PCI_MSI_IRQ_DOMAIN`; the board-scoped hook therefore requests `CONFIG_PCI_MSI=y` as well as `CONFIG_PCIEAER=y`.
- Added a vendor/Orange Pi 5 Plus-only Armbian `custom_kernel_config` hook requesting `CONFIG_DRM_AMDGPU=m`, `CONFIG_HSA_AMD=y`, PCI MSI, and PCIe AER. The AMDGPU module choice preserves independent operation of the RK3588 integrated display stack.
- Added `scripts/validate-amdgpu-kernel-config.sh` to validate the final post-`olddefconfig` .config, and fixture tests for valid/missing AMDGPU/KFD options and board/branch scoping.
- Added CI coverage for the new hook and validator tests on x86-64 and native ARM64 runners.
- The current AMD ROCm 7.14.1 GPU compatibility matrix does not list MI50/gfx906; the older ROCm 6.3.0 documentation lists MI50 as deprecated. Any older MI50 ROCm route must be documented as community/unsupported, not AMD-supported.
- Not yet done: run the actual pinned kernel `olddefconfig`, inspect its resolved .config, compile the kernel/module, build the image, confirm the selected firmware package's files in the rootfs, verify firmware loading and MI50 binding/KFD, or execute a real GPU workload. No hardware or image qualification is claimed.


## 2026-12-16 — Vega 20 firmware package selection

- Inspected the pinned kernel's AMDGPU firmware declarations for GFX9, SDMA, PSP, SMC, VCE, and UVD.
- Confirmed Ubuntu Resolute publishes `linux-firmware-amd-graphics` as an architecture-independent package. The Resolute-updates file list includes the Vega 20 firmware filenames declared by the pinned driver, including the GFX, SDMA, PSP, SMC, and media blobs, compressed as `.bin.zst`.
- Added that package to `PACKAGE_LIST_FAMILY` only for `orangepi5-plus/vendor`; no firmware binaries are copied into this repository.
- Extended the final kernel-config validator to require `CONFIG_FW_LOADER_COMPRESS=y` and `CONFIG_FW_LOADER_COMPRESS_ZSTD=y`, both already present in the pinned vendor config. Added tests for firmware package scoping and the compression prerequisites.
- This is package-source and configuration evidence only. A real image build must still verify the installed files and kernel firmware-load results; no physical MI50 driver test has been performed.


## 2026-12-16 — Pinned kernel Kconfig resolution CI

- Added `.github/workflows/kernel-config.yml`, which reads the immutable Armbian framework/kernel pins from the project lock and checks out those exact commits.
- The job starts from the framework's `linux-rk35xx-vendor.config`, applies the same AMDGPU module, HSA/KFD, PCI MSI, and PCIe AER options requested by the project hook, runs `make ARCH=arm64 olddefconfig`, and validates the resolved kernel `.config`.
- This catches real Kconfig dependency resolution on the pinned source. It is not a kernel/module compile, image build, firmware-load, driver-binding, or physical hardware test.


## 2026-12-16 — Pinned ARM64 kernel/module cross-build CI

- Extended the pinned-source kernel workflow to install the ARM64 cross toolchain and Linux kernel build dependencies.
- The job checks out the exact Armbian framework and Linux RK35xx commits, starts from the pinned Armbian vendor kernel config, applies AMDGPU/KFD/PCIe options, runs `olddefconfig`, and validates the resolved config.
- It then builds `Image` and `modules` with `ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu-` and asserts that the kernel Image and `amdgpu.ko` exist.
- The build is a cross-compile on an Ubuntu x86-64 GitHub runner. It is not a boot test, full Armbian image build, firmware load, MI50 hardware test, or ROCm/HIP workload test.


## AMDGPU scheduler API compatibility patch — 2026-12-16

The pinned-source kernel build previously failed because `include/drm/gpu_scheduler.h` exposes the five-argument `drm_sched_job_init` API (including `drm_client_id`), but the pinned AMDGPU job allocator and its callers still used the old four-argument interface.

Added `userpatches/kernel/rk35xx-vendor-6.1/0001-drm-amdgpu-pass-client-id-to-scheduler.patch`. It updates the AMDGPU allocator declaration/definition, propagates the submitting DRM file's client ID for userspace CS jobs, and supplies zero for internal/KFD jobs. The pinned kernel workflow now verifies and applies this exact patch before Kconfig resolution and cross-build. Exact-head validation is pending; no successful kernel build is claimed yet.


## AMDGPU scheduler API patch validation update — 2026-12-17

The corrected userpatches patch is now accepted by the exact pinned-source workflow. On PR head `b450f40114056bd4780a50afbde495fc7c97a34b`, run [50006300241](https://github.com/HelaFaye/OrangePi5P-Gaming-Armbian/actions/runs/50006300241) passed:
- exact pinned framework and kernel source checkout;
- `git apply --check` and application of the AMDGPU scheduler client-ID patch;
- ARM64 Kconfig resolution and the final AMDGPU/KFD config validator.

The full `Image modules` ARM64 cross-build is still in progress. No successful compile, image build, driver binding, or hardware qualification is claimed yet.


## 2026-12-17 — VexRock licensing and source inventory

The project name is VexRock; repository slug remains `OrangePi5P-Gaming-Armbian`. Added a scoped licensing policy and third-party source inventory on a documentation-only branch. Apache-2.0 is proposed only for original VexRock tooling/docs/tests after rights clearance. Open PR #1's AMDGPU scheduler patch is kernel-derived GPL-2.0-only; PR #2's hook/overlay is an Apache candidate; PR #3's DDR blob and extractor have separate Rockchip terms. The Armbian build, kernel and Radxa U-Boot pins are recorded in the inventory.

No root license, SPDX tags, `.reuse/dep5`, firmware binary or DDR binary was added. PRs #1-#3 remain unmerged in the reviewed main baseline. No image build, firmware modification, board boot or hardware qualification is claimed. Remaining work: review contributor rights, verify exact Rockchip agreement coverage, inventory AMD firmware/package notices, and generate an SBOM/notice bundle from an actual image.

## 2026-12-17 — exact pinned AMDGPU kernel cross-build passed

The updated exact-head run [50006586216](https://github.com/HelaFaye/OrangePi5P-Gaming-Armbian/actions/runs/50006586216) completed successfully for PR head `ebc6befba93c13612071c0ec9224305dd3eecca6`.

- The workflow applied `userpatches/kernel/rk35xx-vendor-6.1/0001-drm-amdgpu-pass-client-id-to-scheduler.patch` to the exact pinned Linux source.
- ARM64 `olddefconfig` completed and the AMDGPU/KFD, PCI/MSI, PCIe/AER, Rockchip host, ARM SMMU and compressed-firmware configuration assertions passed.
- The `Image modules` build completed. The log identifies `arch/arm64/boot/Image` as an ARM64 boot image and `drivers/gpu/drm/amd/amdgpu/amdgpu.ko` as an AArch64 ELF relocatable module.
- This supersedes the earlier failed run/comment [49764434474](https://github.com/HelaFaye/OrangePi5P-Gaming-Armbian/actions/runs/49764434474), which reported the scheduler API mismatch before the compatibility patch was corrected.

This is pinned-source AArch64 cross-build evidence only. No bootable Armbian image, Orange Pi hardware, PCIe/BAR allocation, firmware loading, AMDGPU binding, DRM/Vulkan, KFD, ROCm/HIP execution, or sustained GPU stability has been demonstrated.

## 2026-12-16 — Guarded image customization hook

- Added `userpatches/customize-image.sh`, using Armbian's documented chroot hook and the four documented arguments (release, Linux family, board, desktop selection).
- The hook is narrowly scoped to the pinned `resolute/rk35xx/orangepi5-plus/yes` desktop target. Other targets are left unchanged.
- Added `userpatches/overlay/etc/profile.d/vexrock-gpu.sh`. It sets `HSA_USERPTR_FOR_PAGED_MEM=0` for interactive shells on the documented non-coherent RK3588 PCIe host. It explicitly does not spoof the MI50 gfx version or set experimental `RADV_PERFTEST` flags.
- The hook does not install packages, enable services, change PCIe configuration, pin IRQs, configure zram, flash firmware, or claim GPU support. Systemd services must receive their own reviewed environment configuration.
- Added `tests/test-customize-image.sh` for target scoping, idempotent overlay installation, permissions, and missing-overlay rejection; added Bash syntax and test execution to the existing x64/native-ARM64 CI matrix.
- PR #2 remains stacked on PR #1. Its branch has now incorporated the synchronized PR #1 head `0a1351fc58769e201573ba197b4a4b75dcf11c1a` via a two-parent merge commit; the customization hook remains a separate change.
- Exact-head CI run [50004684039](https://github.com/HelaFaye/OrangePi5P-Gaming-Armbian/actions/runs/50004684039) passed on head `558cfe420c48ec7b0f141db6da4b5ed06610e31e`: x64 ShellCheck/tests, native ARM64 ShellCheck/tests, actionlint, and current Armbian board metadata validation.
- No full image build or physical Orange Pi/MI50 test has been performed. CI validates the hook and fixture behavior only.

## 2026-12-17 — Establish VexRock dependency on the shared mi50-arm core

- Confirmed the ownership boundary: `HelaFaye/mi50-arm` is the common RK3588/MI50 platform core; VexRock is the downstream Orange Pi gaming distribution. Kernel/AMDGPU/KFD/coherency/firmware/ROCm platform work belongs in the core; gaming desktop packages, FEX/Wine/Proton, VKD3D-Proton, controllers, launchers, and per-game configuration belong in VexRock.
- Added `.gitmodules` and the immutable `platform/mi50-arm` gitlink, pinned to core main commit `6ba8629ca3b32f0c9fbafc56a79c9eb2625786b5`. Added `userpatches/config/platform-core.lock` and `scripts/validate-platform-core.sh` / `tests/test-platform-core.sh` to cross-check the gitlink, lock, submodule URL, and checked-out SHA.
- Updated CI to initialize the pinned submodule and run the pin-validation test on x86-64 and native ARM64 runners.
- Documented the downstream boundary and image-build limitation in `docs/PLATFORM-CORE.md`. The core currently provides a platform base image; VexRock still needs a reviewed downstream overlay contract before it can produce a complete gaming image.
- Deliberately did not import VexRock PR #10's separate RK35xx vendor kernel path. It must be reconciled with the shared core before any image-build integration; no duplicate AMDGPU/KFD patch stack is intended.
- This branch has not yet passed its new exact-head CI. No VexRock gaming image has been built, and no physical Orange Pi/MI50 or GTA VI test has been performed.

### Exact-head CI — VexRock core pin

- The first run of the new branch exposed a ShellCheck warning: the parsed gitlink path was not used. The validator was tightened to compare the path as well as gitlink mode, type and SHA.
- Final exact-head workflow run [50215915390](https://github.com/HelaFaye/OrangePi5P-Gaming-Armbian/actions/runs/50215915390) (run #76) passed all four jobs at commit `480b1bf4b745c1b269972bc2fd91a8feba47cabf`: x86-64 shell lint/tests, native ARM64 shell lint/tests, workflow lint, and live Armbian board metadata.
- Both native architectures checked out `platform/mi50-arm` at the immutable lock SHA and passed `tests/test-platform-core.sh`.
- The evidence is limited to repository metadata and script CI. It is not a platform image build, board boot, PCIe/AMDGPU/Vulkan/KFD test, or game execution.
