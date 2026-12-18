# Shared MI50 platform core

## Ownership boundary

VexRock is the downstream Orange Pi 5 Plus gaming distribution. It is built on the shared `mi50-arm` platform core; it must not fork or duplicate the common RK3588/MI50 hardware enablement.

- **`mi50-arm` owns the shared core:** RK3588/MI50 kernel and AMDGPU/KFD integration, PCIe non-coherency handling, shared diagnostics, firmware/ROCm/HIP integration, and the reusable Armbian platform base.
- **VexRock owns the gaming distribution:** desktop and gaming package composition, FEX/Wine/Proton, VKD3D-Proton, controller/input integration, launchers, per-game configuration, and release packaging on top of the core.
- **VexRock owns gaming compatibility:** gaming-specific FEX/Wine/Proton integration, Vulkan and Direct3D translation, controller/input support, per-title configuration, and GTA VI compatibility work. Keep any shared hardware or driver fix in `mi50-arm` and consume it through the pinned core.

`Carbide` is a separate hardened distribution built on `mi50-arm`; it owns Proxmox VE integration, deployment hardening, and serving policy. `OmniCortex` independently owns the AI workbench integrated into Carbide. Neither is a VexRock dependency, and VexRock must not absorb their distribution or AI-workbench responsibilities. This describes repository ownership, not a claim that every repository directly depends on every other one.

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

VexRock's downstream consumer is `scripts/vexrock-customize-image.sh`. It installs Ubuntu Resolute ARM64 gaming diagnostics and prerequisites (`mesa-vulkan-drivers`, `squashfs-tools`, `vulkan-tools`, `vulkan-validationlayers`, `xwayland`, and `gamemode`), plus the exact FEX ARM64 host packages `fex-emu-armv8.0=2612.1-1~r` and `fex-emu-wine=2612.1-1~r` from the official FEX Resolute PPA. The companion package `fex-emu-wine` is part of FEX's ARM64 support; it is not the Windows Wine/Proton runtime. The image also installs `vexrock-runtime-check` and `vexrock-setup-fex-rootfs`. The latter is invoked by the gaming user (without sudo), downloads the catalogued Ubuntu 24.04 x86-64 SquashFS guest, checks FEX's XXH3-64 catalog hash, extracts it with `unsquashfs` into a writable `RootFS/Ubuntu_24_04/` directory, and updates that user's FEX `Config.json` to select the directory while preserving other settings. This is a provisioning command, not an image-build-time download; each user provisions their own guest after first login. Windows Wine/Proton, VKD3D-Proton, Steam, and game payload remain uninstalled.

The current FEX PPA Resolute `binary-arm64/Packages.gz` index was fetched and inspected. It publishes `fex-emu-armv8.0`, `fex-emu-armv8.2`, `fex-emu-armv8.4`, and `fex-emu-wine` at version `2612.1-1~r`. VexRock pins the conservative ARMv8.0 packages to that exact version. The package index lists SHA-256 `a13b7b4bc7911e3a9f0f29c8aaeb5d576930846525529afa6fae30396d91b205` for `fex-emu-armv8.0` and `146bcf48276fd8d57bbf799ff0297113ff62972449cb0651694b48ce62de6532` for `fex-emu-wine`; apt's signed repository metadata is relied on for package integrity. CI uses fake apt tools and does not download or install the packages, so a real Resolute package install remains a build-time gate. FEX's official RootFS catalog publishes Ubuntu 24.04 x86-64 SquashFS at `https://rootfs.fex-emu.gg/Ubuntu_24_04/2026-08-11/Ubuntu_24_04.sqsh` with catalog XXH3-64 hash `3517e0e5ea25a473`. VexRock installs `squashfs-tools` (Resolute ARM64 package `1:4.7.5-1`); `scripts/vexrock-setup-fex-rootfs.sh` downloads the catalogued image to the invoking user's FEX `RootFS` data directory, validates it using `FEXRootFSFetcher`'s XXH3-64 implementation, extracts it into a writable `RootFS/Ubuntu_24_04/` directory with `unsquashfs`, and atomically selects `RootFS=Ubuntu_24_04` in that user's FEX `Config.json` while preserving other values. The compressed archive is retained for future `--check` revalidation; `--status` checks only the extracted tree/config and avoids rehashing the archive. The setup command refuses root execution, Steam compatibility contexts, bad hashes, malformed configuration, invalid existing guest directories, and silent replacement of an invalid archive. The mock test covers download, hash-check, extraction, writable directory markers, config preservation, and idempotence. `scripts/vexrock-fex-smoke.sh` then runs `FEXBash -c` and requires the guest's `uname -m` to report `x86_64`; its test mocks FEXBash and validates pass/fail behavior. Neither script fixture downloads the actual guest or qualifies FEX execution on the built target.

VexRock also installs `vexrock-fex-guest-chroot` and `vexrock-install-guest-wine`. The former uses the official `chroot.py` path for safe guest package changes (FEXBash is not a package-management chroot); it verifies host dependencies, refuses stale mounts, and preserves the guest command's exit status. The latter, when explicitly run by the gaming user, installs Ubuntu 24.04 amd64 `wine64=9.0~repack-4build3` and `wine64-preloader=9.0~repack-4build3` inside the x86-64 guest and verifies the installed loader using `dpkg-query`. This is a fallback baseline for testing a Windows x64 process under full x86-64 FEX translation. `scripts/vexrock-wine-smoke.sh` verifies the installed Wine loader starts through `FEXBash` and reports Wine 9.x on an x86-64 guest. `scripts/vexrock-windows-pe-smoke.sh` goes one step further: it runs Wine's built-in `cmd.exe /c ver` and requires a `Microsoft Windows` version banner, exercising Wine's Windows PE loader in principle. CI mocks FEXBash output; neither command has been run on the physical Orange Pi or against the real downloaded guest yet. It is not Proton and does not include VKD3D-Proton or any GTA VI files.

The separate ARM64EC/WoW64 route is still experimental. VexRock installs FEX's `fex-emu-wine` module package on the ARM64 host, but not an ARM64 Wine runtime. FEX 2612 release notes say FEX now uses new ARM64EC AVX support in Wine and removed a downstream Wine patch; however, FEX's ARM64EC guide still recommends its Wine fork for best results and describes building Wine for `arm64ec,aarch64,i386`. The linked `bylaws/wine` `upstream-arm64ec` branch has not been adopted because its inspected head is old relative to FEX 2612. Do not treat the PPA DLL modules as a complete Wine installation. Build and qualify a current ARM64 Wine with the FEX modules separately before choosing it over the x86-64 guest baseline. Valve's Proton documentation says ARM64 Proton builds cannot be used in x86 Steam running through FEX; keep the Windows Wine/Proton environment and GTA VI compatibility runtime x86-64.

VKD3D-Proton's driver requirements include Vulkan 1.3, one million update-after-bind descriptors for each applicable descriptor type, the descriptor-indexing features, `samplerMirrorClampToEdge`, `shaderDrawParameters`, `VK_EXT_robustness2`, and `VK_KHR_push_descriptor`. Mesh shaders additionally require `VK_EXT_mesh_shader`. None of these device capabilities is qualified for the physical MI50 on RK3588. The first downstream customizer is not proof of Vulkan functionality or a completed gaming image.

References: [FEX 2612 release notes](https://fex-emu.com/FEX-2612/), [FEX ARM64EC guide](https://wiki.fex-emu.com/index.php/Development:ARM64EC), [Ubuntu Noble amd64 `wine64` package](https://packages.ubuntu.com/en/noble/amd64/wine64), [Ubuntu Noble amd64 `wine64-preloader` package](https://packages.ubuntu.com/noble/amd64/otherosfs/wine64-preloader), [Ubuntu `libwine` dependencies](https://packages.ubuntu.com/en/noble/amd64/libwine), [FEX supported distributions and prerequisites](https://github.com/FEX-Emu/FEX#prerequisites), [FEX x86-64 RootFS quick start](https://github.com/FEX-Emu/FEX#quick-start), [Valve Proton ARM64 build note](https://github.com/ValveSoftware/Proton#arm64-builds), [VKD3D-Proton driver requirements](https://github.com/HansKristian-Work/vkd3d-proton#drivers), [VKD3D-Proton mesh shader requirement](https://github.com/HansKristian-Work/vkd3d-proton/blob/master/CHANGELOG.md).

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

## GTA VI feasibility and downstream validation

### Current platform constraint — checked 2026-12-17

Rockstar's current platform listing identifies **PlayStation 5 and Xbox Series X|S** as the available GTA VI platforms; it does not list a Windows PC release ([Rockstar platform/edition support](https://support.rockstargames.com/articles/4QfG4FmZCf5W1gS8jy4UVT/grand-theft-auto-vi-platform-editions-and-versions), [Rockstar launch announcement](https://www.rockstargames.com/newswire/article/39akk424a9oo53/grand-theft-auto-vi-now-available)). Do not assume a Windows x86-64 GTA VI executable exists.

The Xbox packaging model is distinct from Windows PC packaging: Microsoft's GDK documentation specifies **XVC for Xbox console games** and **MSIXVC for PC games** ([Microsoft game-package guidance](https://learn.microsoft.com/en-us/gaming/game-publishing/tutorial-xbox-managed/how-to-create-a-package)). The current VexRock FEX + x86-64 Ubuntu guest + Wine path is a Windows-PC compatibility path. Wine's built-in `cmd.exe /c ver` smoke test proves only that the generic Wine Windows-PE loader reaches its version command; it does not parse, install, launch, or emulate an Xbox Series X|S XVC package, Xbox OS, or Gaming Runtime. Do not count the Wine/PE smoke as GTA VI compatibility evidence.

### Required decision and gates

1. Keep the existing FEX guest, guest chroot, Wine installer, Wine startup, and Windows-PE smoke as reusable **generic Windows-PC runtime groundwork** in VexRock. Do not describe it as a GTA VI launcher.
2. For the currently released Xbox edition, first conduct a separate feasibility and legal review of the Xbox Series X|S package/runtime boundary: XVC packaging, platform services, title identity/signing, executable ABI, OS/GDK dependencies, graphics command interface, and the available evidence for any compatible runtime. Do not assume that a retail console package can be decrypted, installed, or executed on Linux; do not put game packages, keys, dumps, or proprietary assets in git or CI.
3. Reassess this path if Rockstar publishes a Windows PC edition. Only then treat x86-64 FEX + Wine/Proton as a candidate execution route, subject to the game's actual DRM/launcher requirements and measured Vulkan/D3D12 compatibility.
4. Before any local game launch claim, validate the exact Orange Pi 5 Plus image and MI50 hardware: PCIe link and BAR resources, AMDGPU binding and firmware, DRM render node, RADV device enumeration, required Vulkan extensions/features, and a real Vulkan workload.
5. For a Windows-PC route, test a synthetic x86-64 D3D12 workload under the selected Wine/Proton + VKD3D-Proton stack before attempting the game. Record the exact runtime, driver, GPU, extensions, feature results, logs, and frame-time/memory measurements.
6. Keep cloud streaming as a distinct remote-play option, not evidence that GTA VI executes locally on the RK3588/MI50.

All game packages, binaries, assets, dumps, shader caches, screenshots, and recordings remain outside git and CI. Hardware and game-compatibility claims require exact target evidence.
