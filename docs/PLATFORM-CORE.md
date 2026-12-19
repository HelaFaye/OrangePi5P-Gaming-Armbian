# Shared MI50 platform core

## Ownership boundary

VexRock is the downstream Orange Pi 5 Plus gaming distribution. It is built on the shared `mi50-arm` platform core; it must not fork or duplicate the common RK3588/MI50 hardware enablement.

- **`mi50-arm` owns the shared core:** RK3588/MI50 kernel and AMDGPU/KFD integration, PCIe non-coherency handling, shared diagnostics, firmware/ROCm/HIP integration, and the reusable Armbian platform base.
- **VexRock owns the gaming distribution:** desktop and gaming package composition, FEX/Wine/Proton, VKD3D-Proton, controller/input integration, launchers, per-game configuration, and release packaging on top of the core.
- **VIctory owns title compatibility:** Xbox Series PE loading, HLE/API emulation, GPU command translation, shader translation, and GTA VI-specific compatibility work.

Shared kernel, firmware, coherency, and ROCm changes belong in `mi50-arm` first. VexRock should consume them through this immutable gitlink. Do not copy patches or rebuild a second AMDGPU/KFD stack here.

## Current source pin

| Input | Value |
|---|---|
| Submodule path | `platform/mi50-arm` |
| Repository | `https://github.com/HelaFaye/mi50-arm.git` |
| Pinned commit | `d3c9f9a9ef7ceccf6d2a4fccdd26c2fc3874a052` |
| Lock file | `userpatches/config/platform-core.lock` |
| Git submodule declaration | `.gitmodules` |

The pin is the temporary `mi50-arm` integration commit `d3c9f9a9ef7ceccf6d2a4fccdd26c2fc3874a052` on branch `integration/all-open-prs-20261219`. It combines current mi50-arm main with PR #21 (Resolute 6.18.68 image rebuild) and PR #22 (downstream image customization contract). This commit is reachable in the mi50-arm repository, but has not yet been merged to mi50-arm main. Its exact-image RK3588 QEMU job failed at UEFI boot (Boot0000 `mmc 1`, `err=-14`); the ARM64 compile and userspace/customizer checks passed, while the self-hosted MI50 run was skipped. This is candidate integration evidence, not board qualification. Keep the pin on this candidate for cross-repository integration testing; update it to the final accepted mi50-arm main commit before promoting VexRock to a release.

CI checks out the submodule at the gitlink SHA and runs `tests/test-platform-core.sh`, which compares the submodule configuration, lock file, gitlink object, and checked-out commit. A gitlink pin alone does not build an image or prove hardware operation.

## Image composition: current limitation

The selected `mi50-arm` revision already provides the shared Resolute platform image builder and MI50 base-image customizer. That base image is a core platform image, not a VexRock gaming release. It does not include the VexRock gaming layer or prove Orange Pi/MI50 hardware operation.

The integrated mi50-arm candidate now provides a downstream image-customization contract through PR #22. VexRock must consume that interface rather than introduce another Armbian kernel configuration or copy the core's kernel patches. The contract is present in the temporary mi50-arm candidate, not yet on mi50-arm main, and the complete VexRock gaming image is not yet assembled or qualified.

Next: validate the PR #22 contract through a disposable VexRock image build, verify the overlay path and SHA-256 manifest, and run the exact resulting image through boot and runtime smoke tests. The core must continue to own the kernel/driver/firmware/ROCm stack; VexRock should add only downstream user-space packages and game-runtime configuration.

Do not merge the existing VexRock PR #10 pinned vendor-kernel baseline as the MI50 platform base without reconciling it with this core. PR #10 selects a separate RK35xx vendor kernel source and its own AMDGPU/KFD config path; independently enabling those alongside the core would create competing kernel/driver ownership and patch provenance.

## GTA VI downstream validation sequence

1. Boot the exact mi50-arm-derived image and run its read-only board/GPU diagnostics.
2. Validate MI50 PCIe link training, BAR resources, AMDGPU binding, firmware loading, DRM render node, and the RADV Vulkan device.
3. Validate the required Vulkan extensions and D3D12 features through the selected VKD3D-Proton version. GFX906 mesh-shader support must be measured, not assumed.
4. Add and test FEX, an x86-64 root filesystem, Wine/Proton, VKD3D-Proton, and controller/input support in the VexRock layer.
5. Test a synthetic Windows x86-64 D3D12 program first. Only then test VIctory startup and, later, the user's locally supplied Xbox Series game package.
6. Measure the 16 GB host memory ceiling, MI50 VRAM use, and frame times. The MI50's HBM is not host RAM.

All game packages, binaries, assets, dumps, shader caches, screenshots, and recordings remain outside git and CI. Hardware and game-compatibility claims require exact target evidence.
