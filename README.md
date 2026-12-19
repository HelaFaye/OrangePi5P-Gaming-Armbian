# VexRock — Orange Pi 5 Plus + Radeon-flashed MI50 Armbian

This repository is intended to hold a reproducible Armbian image recipe for an Orange Pi 5 Plus (RK3588, 16 GB) paired with an AMD Instinct MI50 32 GB accelerator through an M.2-to-OCuLink PCIe connection.

**Current status: pinned build foundation with a board-scoped AMDGPU/KFD hook, pinned-source kernel/module cross-build workflow, and a guarded image customization hook; no image or hardware qualification yet.** The repository contains engineering documentation, read-only hardware diagnostics, an upstream Armbian board-metadata validator, a pinned stock desktop profile, a guarded build entrypoint, a board-scoped AMDGPU/KFD kernel-config hook, config validators, tests, and GitHub Actions checks. A dedicated CI workflow resolves the hook's options through `olddefconfig` and cross-builds the kernel image and modules on the exact pinned kernel source. The result is compile evidence, not proof of MI50 runtime operation. The profile selects Ubuntu's `linux-firmware-amd-graphics` package for the board, but image-level firmware installation/loading and ROCm/HIP userspace remain unverified.

## Target architecture

- Board: Orange Pi 5 Plus, RK3588, 16 GB RAM.
- Accelerator: Radeon-flashed AMD Instinct MI50 32 GB, Vega 20 / gfx906.
- Link: board M.2 PCIe connection to OCuLink adapter/cabling and externally powered GPU.
- OS/build framework: Armbian. Current upstream board metadata advertises `current`, `edge`, and `vendor` kernel targets. The initial pinned stock desktop profile selects the `vendor` kernel and Ubuntu 26.04 Resolute with KDE Plasma minimal; see [the build guide](docs/BUILD.md).
- Intended workloads: desktop gaming/emulation and GPU-accelerated inference, with CPU fallback.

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

The GitHub Actions workflows run on x64 and native ARM64 GitHub-hosted runners. The main workflow performs Bash syntax checks, ShellCheck, diagnostic-collector and validator tests, AMDGPU/KFD hook/config-fixture tests, workflow lint, and a live Armbian board metadata check. A second workflow checks the pinned desktop profile and kernel/U-Boot family overrides; a third resolves the pinned RK35xx vendor Kconfig, validates the final `.config`, and cross-builds the kernel image and modules with AMDGPU/KFD enabled.

These checks validate scripts and upstream metadata; they do not build a bootable Armbian image or emulate the RK3588 PCIe root complex. GitHub's standard runners expose 14 GB of storage, while Armbian documents roughly 50 GB of free disk for builds, so a full image build is not placed on the standard runner path.

## Build status

A guarded image-build entrypoint and a pinned stock desktop profile are now published. The project pins the Armbian framework, RK35xx vendor kernel, and Radxa U-Boot sources and checks the board-definition checksum. The documented Trixie minimal configuration remains a lightweight upstream smoke-test option; the project's selected desktop profile is Resolute KDE Plasma. Neither the image build nor target hardware has yet been validated.

## Pinned build baseline

The first stock desktop build profile and its source pins are documented in [the build guide](docs/BUILD.md). It targets Ubuntu 26.04 Resolute with KDE Plasma on the Orange Pi 5 Plus vendor kernel. This is a starting Armbian desktop image, not an MI50-enabled or hardware-qualified image.

Run the non-building preflight against an existing clean Armbian checkout at the pinned revision:

```bash
scripts/build-image.sh --check /path/to/armbian/build
```

Do not treat a successful preflight, image build, or CI run as PCIe, graphics, or MI50 compute qualification.


The project is named **VexRock**; the GitHub repository slug remains `OrangePi5P-Gaming-Armbian`. Licensing scope and upstream provenance are tracked in [docs/LICENSING.md](docs/LICENSING.md) and [docs/THIRD_PARTY_INVENTORY.md](docs/THIRD_PARTY_INVENTORY.md). No root license has been adopted.

The reusable MI50 platform base is provided by the pinned `mi50-arm` core; VexRock must not maintain a competing AMDGPU/KFD kernel stack. The gaming distribution still needs to consume the reviewed downstream image contract and pass the exact integrated image-build and runtime gates. The current source pin is recorded in `docs/PLATFORM-CORE.md` and `userpatches/config/platform-core.lock`.
