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
| Pinned commit | `e05c4df0043d14bf651cb1bb0aaa99c37f9d2e71` |
| Lock file | `userpatches/config/platform-core.lock` |
| Git submodule declaration | `.gitmodules` |

This VexRock integration branch pins the core's downstream image-hook contract at `e05c4df0043d14bf651cb1bb0aaa99c37f9d2e71`, the current head of mi50-arm PR #22. This is a review dependency, not yet a production pin: PR #22 must pass exact-head CI and merge before VexRock's release branch is repinned to the resulting merge commit. The gitlink remains immutable. It is not the separate unmerged Linux 6.18.68 follow-up branch. Updating the pin requires review of the core commit, kernel/ROCm source locks, CI results, patch provenance, and downstream compatibility; do not follow a moving branch automatically.

CI checks out the submodule at the gitlink SHA and runs `tests/test-platform-core.sh`, which compares the submodule configuration, lock file, gitlink object, and checked-out commit. A gitlink pin alone does not build an image or prove hardware operation.

## Image composition: current limitation

The selected `mi50-arm` revision already provides the shared Resolute platform image builder and MI50 base-image customizer. That base image is a core platform image, not a VexRock gaming release. It does not include the VexRock gaming layer or prove Orange Pi/MI50 hardware operation.

The core's downstream customization contract is being added in mi50-arm PR #22. It validates an all-or-none source identity: downstream ID, clean Git checkout, exact origin URL, immutable commit SHA, tracked relative hook path, and SHA-256. It stages the hook and runs it after the MI50 core customizer. The exact hook identity is recorded in the image manifest. The core remains the owner of kernel, AMDGPU/KFD, firmware, PCIe coherency, and ROCm/HIP.

VexRock's first consumer is added in its downstream integration branch via `scripts/vexrock-customize-image.sh`. It installs only Ubuntu Resolute ARM64 gaming diagnostics and prerequisites: `mesa-vulkan-drivers`, `vulkan-tools`, `vulkan-validationlayers`, `xwayland`, and `gamemode`. It also installs `vexrock-runtime-check` to report runtime-tool availability and enumerate Vulkan devices. This is a first user-space layer, not a complete game runtime: it does not install FEX, Wine/Proton, VKD3D-Proton, Steam, or the GTA VI package.

The VexRock hook is intentionally conservative about FEX, but Resolute is not a hard installer rejection. The upstream FEX README's tested-host list still ends at Ubuntu 25.04, while the current `InstallFEX.py` explicitly accepts Ubuntu 26.04 and the FEX PPA has a `resolute` suite directory. The exact FEX ARM64 package index/version set for that suite has not yet been verified. FEX requires an x86-64 RootFS: the current public FEX RootFS catalog lists an Ubuntu 24.04 guest image but no Ubuntu 26.04 artifact, even though the source repository contains a 26.04 build recipe. Before installing FEX, verify and pin the Resolute ARM64 FEX package versions/hashes and select a hash-pinned 24.04 guest or build a reproducible 26.04 x86-64 guest. Valve's Proton documentation says ARM64 Proton builds cannot be used in x86 Steam running through FEX; keep the Wine/Proton guest and VIctory Windows runtime x86-64. Do not use an unpinned curl-to-shell/Python install script.

VKD3D-Proton's driver requirements include Vulkan 1.3, one million update-after-bind descriptors for each applicable descriptor type, the descriptor-indexing features, `samplerMirrorClampToEdge`, `shaderDrawParameters`, `VK_EXT_robustness2`, and `VK_KHR_push_descriptor`. Mesh shaders additionally require `VK_EXT_mesh_shader`. None of these device capabilities is qualified for the physical MI50 on RK3588. The first downstream customizer is not proof of Vulkan functionality or a completed gaming image.

References: [FEX supported distributions and prerequisites](https://github.com/FEX-Emu/FEX#prerequisites), [FEX x86-64 RootFS quick start](https://github.com/FEX-Emu/FEX#quick-start), [Valve Proton ARM64 build note](https://github.com/ValveSoftware/Proton#arm64-builds), [VKD3D-Proton driver requirements](https://github.com/HansKristian-Work/vkd3d-proton#drivers), [VKD3D-Proton mesh shader requirement](https://github.com/HansKristian-Work/vkd3d-proton/blob/master/CHANGELOG.md).

## Build the VexRock image through the core

The supported VexRock build entry point is `bash scripts/build-vexrock-image.sh`. It verifies the clean VexRock checkout and exact `platform/mi50-arm` gitlink, computes the tracked customizer SHA-256, exports the six downstream source-identity fields, and delegates to the core's `run-mi50-resolute-image-local.sh`. The wrapper does not build or patch a separate kernel/AMDGPU/KFD/ROCm stack.

From a clean, committed VexRock checkout with its submodule initialized and a large external x86-64 Linux build volume:

```bash
MI50_BUILDER_ROOT=/path/to/large-volume/mi50-builder \
  bash scripts/build-vexrock-image.sh all --check-only
```

After preflight succeeds, build:

```bash
MI50_BUILDER_ROOT=/path/to/large-volume/mi50-builder \
  bash scripts/build-vexrock-image.sh all
```

Use `image` instead of `all` only when the pinned core's validated cross-built ROCm prefix already exists under the selected builder root. The core runner enforces its own resource requirements (at least 24 GiB RAM and 120 GiB free space for `all`; 50 GiB for `image`), Armbian/Docker prerequisites, source pins, and sudo checks. The wrapper deliberately does not expose publication.

The wrapper is covered by shell tests and exact-head CI, but no VexRock image has yet been built through it. The resulting image still needs a boot on the exact Orange Pi 5 Plus, PCIe/BAR and AMDGPU bring-up, Vulkan feature and workload tests, and then FEX/Wine/Proton/VKD3D qualification. Do not build a second kernel/AMDGPU stack here.

Do not merge the existing VexRock PR #10 pinned vendor-kernel baseline as the MI50 platform base without reconciling it with this core. PR #10 selects a separate RK35xx vendor kernel source and its own AMDGPU/KFD config path; independently enabling those alongside the core would create competing kernel/driver ownership and patch provenance.

## GTA VI downstream validation sequence

1. Boot the exact mi50-arm-derived image and run its read-only board/GPU diagnostics.
2. Validate MI50 PCIe link training, BAR resources, AMDGPU binding, firmware loading, DRM render node, and the RADV Vulkan device.
3. Validate the required Vulkan extensions and D3D12 features through the selected VKD3D-Proton version. GFX906 mesh-shader support must be measured, not assumed.
4. Add and test FEX, an x86-64 root filesystem, Wine/Proton, VKD3D-Proton, and controller/input support in the VexRock layer.
5. Test a synthetic Windows x86-64 D3D12 program first. Only then test VIctory startup and, later, the user's locally supplied Xbox Series game package.
6. Measure the 16 GB host memory ceiling, MI50 VRAM use, and frame times. The MI50's HBM is not host RAM.

All game packages, binaries, assets, dumps, shader caches, screenshots, and recordings remain outside git and CI. Hardware and game-compatibility claims require exact target evidence.
