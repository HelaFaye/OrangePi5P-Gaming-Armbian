# VexRock — Orange Pi 5 Plus + Radeon-flashed MI50 Armbian

This repository is intended to hold a reproducible Armbian image recipe for an Orange Pi 5 Plus (RK3588, 16 GB) paired with an AMD Instinct MI50 32 GB accelerator through an M.2-to-OCuLink PCIe connection.

**Current status: shared-core pin and first downstream Vulkan diagnostic customizer; no complete VexRock image built yet.** The repository contains read-only hardware diagnostics, pinned `mi50-arm` integration, a guarded VexRock image customizer for Ubuntu Resolute ARM64 gaming diagnostics, tests, and GitHub Actions checks. The current layer does not install FEX/Wine/Proton/VKD3D-Proton or game files. No bootable image or physical MI50 qualification is claimed.

## Target architecture

- Board: Orange Pi 5 Plus, RK3588, 16 GB RAM.
- Accelerator: Radeon-flashed AMD Instinct MI50 32 GB, Vega 20 / gfx906.
- Link: board M.2 PCIe connection to OCuLink adapter/cabling and externally powered GPU.
- OS/build framework: Armbian. Current upstream board metadata advertises `current`, `edge`, and `vendor` kernel targets. `vendor` is the working candidate; release selection is being updated against current published images rather than retaining the older Noble handoff assumption.
- Intended workloads: desktop gaming/emulation and GPU-accelerated inference, with CPU fallback.

## Shared MI50 platform core

VexRock is built on the shared [mi50-arm platform core](https://github.com/HelaFaye/mi50-arm). The core owns RK3588/MI50 hardware enablement, kernel/AMDGPU/KFD integration, PCIe coherency handling, firmware, and the reusable platform base. VexRock owns the downstream gaming distribution: desktop packages, FEX/Wine/Proton, VKD3D-Proton, controller/input integration, launchers, and game-specific configuration.

The dependency is pinned as the `platform/mi50-arm` git submodule. This downstream integration branch pins the optional image-customizer contract under mi50-arm PR #22; the production pin must be updated to the merged core commit after review. See [the platform-core contract](docs/PLATFORM-CORE.md). Do not copy the core's kernel patches or create a second AMDGPU/KFD stack in VexRock.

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

## Continuous integration

The GitHub Actions workflow in `.github/workflows/ci.yml` runs on x64 and native ARM64 GitHub-hosted runners. It performs Bash syntax checks, ShellCheck, diagnostic-collector smoke tests, board-metadata validator tests, and actionlint validation. A scheduled job also rechecks the current upstream Armbian Orange Pi 5 Plus board configuration at a recorded commit SHA.

These checks validate scripts and upstream metadata; they do not build a bootable Armbian image or emulate the RK3588 PCIe root complex. GitHub's standard runners expose 14 GB of storage, while Armbian documents roughly 50 GB of free disk for builds, so a full image build is not placed on the standard runner path.

## Build status

The first VexRock downstream customizer and the `bash scripts/build-vexrock-image.sh` delegation wrapper are now covered by script tests and CI. The wrapper passes VexRock's pinned source identity to the shared `mi50-arm` builder; it does not build another kernel or AMDGPU stack. For a first full build, set `MI50_BUILDER_ROOT` to a large external x86-64 Linux volume and run `bash scripts/build-vexrock-image.sh all --check-only`, then `bash scripts/build-vexrock-image.sh all`. The core builder requires at least 24 GiB RAM and 120 GiB free storage for the full build. The built image still needs physical boot and hardware qualification. The customizer installs Vulkan diagnostics, XWayland, GameMode, and version-pinned FEX ARM64 host packages (`2612.1-1~r`) from the verified Resolute PPA index. It does not yet provision the x86-64 guest RootFS for the actual gaming user, Windows Wine/Proton, or VKD3D-Proton. The official catalog does provide an Ubuntu 24.04 x86-64 EroFS image with a published FEX hash; guest download, verification, placement, and default selection remain to be implemented and tested. Do not use a moving installer or create an independent AMDGPU/KFD kernel baseline here.


The project is named **VexRock**; the GitHub repository slug remains `OrangePi5P-Gaming-Armbian`. Licensing scope and upstream provenance are tracked in [docs/LICENSING.md](docs/LICENSING.md) and [docs/THIRD_PARTY_INVENTORY.md](docs/THIRD_PARTY_INVENTORY.md). No root license has been adopted.
