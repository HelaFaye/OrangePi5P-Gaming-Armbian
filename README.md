# VexRock — Orange Pi 5 Plus + Radeon-flashed MI50 Armbian

This repository is intended to hold a reproducible Armbian image recipe for an Orange Pi 5 Plus (RK3588, 16 GB) paired with an AMD Instinct MI50 32 GB accelerator through an M.2-to-OCuLink PCIe connection.

**Current status: shared-core pin, VexRock gaming customizer, pinned FEX ARM64 host, and per-user guest setup command; no complete VexRock image built yet.** The repository contains read-only hardware diagnostics, pinned `mi50-arm` integration, a guarded Ubuntu Resolute ARM64 gaming layer, per-user x86-64 FEX guest provisioning, tests, and GitHub Actions checks. Windows Wine is not installed by the image build; a gaming user can explicitly run `vexrock-install-guest-wine` inside the writable x86-64 guest. Proton and VKD3D-Proton remain uninstalled. No bootable image or physical MI50 qualification is claimed.

## Target architecture

- Board: Orange Pi 5 Plus, RK3588, 16 GB RAM.
- Accelerator: Radeon-flashed AMD Instinct MI50 32 GB, Vega 20 / gfx906.
- Link: board M.2 PCIe connection to OCuLink adapter/cabling and externally powered GPU.
- OS/build framework: Armbian. Current upstream board metadata advertises `current`, `edge`, and `vendor` kernel targets. `vendor` is the working candidate; release selection is being updated against current published images rather than retaining the older Noble handoff assumption.
- Intended workloads: desktop gaming/emulation and GPU-accelerated inference, with CPU fallback.

## Shared MI50 platform core

VexRock is built on the shared [mi50-arm platform core](https://github.com/HelaFaye/mi50-arm). The core owns RK3588/MI50 hardware enablement, kernel/AMDGPU/KFD integration, PCIe coherency handling, firmware, and the reusable platform base. VexRock owns the downstream gaming distribution: desktop packages, FEX/Wine/Proton, VKD3D-Proton, controller/input integration, launchers, and game-specific configuration.

The dependency is pinned as the `platform/mi50-arm` git submodule at temporary integration commit `d3c9f9a9ef7ceccf6d2a4fccdd26c2fc3874a052` (branch `integration/all-open-prs-20261219`). This combines mi50-arm PR #21 and #22 but is not merged to core main. Its exact-image RK3588 QEMU boot failed at UEFI (`Boot0000 'mmc 1'`, `err=-14`), so the pin is for cross-repository integration testing only. Update it to the accepted mi50-arm main commit before release. See [the platform-core contract](docs/PLATFORM-CORE.md). Do not copy the core's kernel patches or create a second AMDGPU/KFD stack in VexRock.

## Engineering gates

1. Confirm exact board PCIe controller, lane width, link speed, firmware configuration, and resource windows.
2. Prove reliable MI50 enumeration and BAR assignment through the complete adapter/cable chain.
3. Prove kernel AMDGPU binding and stable DRM operation on AArch64.
4. Test Vulkan separately from KFD/ROCm/HIP; neither implies the other.
5. Validate each gaming/emulation application and inference backend independently.
6. Produce a reproducible Armbian image and publish its source pins, build manifest, checksums, and test evidence.

See [the technical audit](docs/TECHNICAL-AUDIT.md), [the plan](docs/PLAN.md), and [progress](docs/PROGRESS.md).

## Important constraints

- A PCIe x4 electrical link is not proof that the host can allocate every BAR/resource the MI50 requires.
- The MI50 is a server accelerator; external power and cooling must be engineered independently of the SBC.
- ROCm support on ARM64 must not be inferred from AMDGPU driver compilation or PCIe enumeration.
- VBIOS flashing and proprietary/copyrighted game payload provisioning are explicitly outside the automated image build.
- CI, cross-compilation, and emulation are not substitutes for testing on the actual Orange Pi 5 Plus and exact MI50 card.

## Pinned Armbian base profile

The repository also retains the pinned Orange Pi 5 Plus/vendor-kernel/Ubuntu Resolute/KDE Plasma baseline and its AMDGPU/KFD configuration and cross-build validation. See [docs/BUILD.md](docs/BUILD.md). This baseline is useful for source/profile verification; the current VexRock gaming image entry point is `scripts/build-vexrock-image.sh`, which delegates shared kernel and ROCm work to the pinned `mi50-arm` core. Do not use the standalone legacy kernel path to create a second competing AMDGPU/KFD stack.

## Continuous integration

The GitHub Actions workflow in `.github/workflows/ci.yml` runs on x64 and native ARM64 GitHub-hosted runners. It performs Bash syntax checks, ShellCheck, diagnostic-collector smoke tests, board-metadata validator tests, and actionlint validation. A scheduled job also rechecks the current upstream Armbian Orange Pi 5 Plus board configuration at a recorded commit SHA.

These checks validate scripts and upstream metadata; they do not build a bootable Armbian image or emulate the RK3588 PCIe root complex. GitHub's standard runners expose 14 GB of storage, while Armbian documents roughly 50 GB of free disk for builds, so a full image build is not placed on the standard runner path.

## Build status

The first VexRock downstream customizer and the `bash scripts/build-vexrock-image.sh` delegation wrapper are covered by script tests and CI. The wrapper passes VexRock's pinned source identity to the shared `mi50-arm` builder; it does not build another kernel or AMDGPU stack. For a first full build, set `MI50_BUILDER_ROOT` to a large external x86-64 Linux volume and run `bash scripts/build-vexrock-image.sh all --check-only`, then `bash scripts/build-vexrock-image.sh all`. The core builder requires at least 24 GiB RAM and 120 GiB free storage for the full build. The built image still needs physical boot and hardware qualification. The customizer installs Vulkan diagnostics, XWayland, GameMode, `squashfs-tools`, and version-pinned FEX ARM64 host packages (`2612.1-1~r`) from the verified Resolute PPA index. The gaming user can run `vexrock-setup-fex-rootfs` to download the catalogued Ubuntu 24.04 x86-64 SquashFS guest, verify it with FEX's own XXH3-64 hash, extract it into a writable `RootFS/Ubuntu_24_04/` directory, and select that directory in the user's FEX config. `vexrock-fex-smoke` then checks the guest integrity and runs a minimal shell command through `FEXBash`, verifying that the emulated environment reports `x86_64`. `vexrock-fex-guest-chroot --check` checks the official FEX guest package-management route; `vexrock-install-guest-wine` optionally installs Ubuntu Noble's pinned amd64 `wine64` / `wine64-preloader` plus the matching `wine32:i386` loader. It explicitly enables i386 multiarch because Noble's `wine64` recommends that loader and the guest install uses `--no-install-recommends`; `vexrock-wine-smoke` verifies Wine 9.x startup; and `vexrock-windows-pe-smoke` runs Wine's built-in `cmd.exe /c ver` and requires a `Microsoft Windows` banner. The helper fixtures are mocked, and the native ARM64 hosted CI job has provisioned a real Ubuntu 24.04 x86-64 FEX guest and passed the x86-64 guest-shell and Wine version smokes. The Windows-PE smoke still fails during prefix initialization because the builtin DLL search path is unresolved. None of these hosted-runner checks qualifies the physical Orange Pi/MI50 hardware. Proton and VKD3D-Proton remain uninstalled. Do not use a moving installer or create an independent AMDGPU/KFD kernel baseline here.


The project and canonical GitHub repository are **VexRock**: [github.com/HelaFaye/VexRock](https://github.com/HelaFaye/VexRock). Licensing scope and upstream provenance are tracked in [docs/LICENSING.md](docs/LICENSING.md) and [docs/THIRD_PARTY_INVENTORY.md](docs/THIRD_PARTY_INVENTORY.md). No root license has been adopted.


## Current integration gate status

The last completed native ARM64 FEX/Wine end-to-end run [#50467472835](https://github.com/HelaFaye/VexRock/actions/runs/50467472835), on an earlier candidate head, provisioned the Ubuntu 24.04 x86-64 guest and passed the guest-shell and Wine-version checks, but failed Wine's real Windows-PE prefix initialization because `kernel32.dll` could not be loaded. The next PE/CLI candidate now discovers amd64/i386 Wine builtin directories from the installed `libwine` package manifests, validates the core DLL files, and sets Wine's documented `WINEDLLPATH`; this remains an unverified fix until a fresh native ARM64 run passes. The OpenEra CLI launch remains gated on the PE smoke. All Windows x64 OpenEra jobs in run #50467472835 passed for the candidates then wired into CI, but they do not prove Wine PE startup, GameCore API coverage, D3D12 support, or GTA VI compatibility. The mi50-arm candidate image's RK3588 QEMU UEFI boot also remains failed; no physical Orange Pi 5 Plus + MI50 qualification is claimed.
