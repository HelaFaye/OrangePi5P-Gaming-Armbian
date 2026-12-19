# Implementation plan

## Phase 0 — Establish evidence and constraints
- [x] Establish the shared platform-core boundary and pin `HelaFaye/mi50-arm` at immutable commit `6ba8629ca3b32f0c9fbafc56a79c9eb2625786b5` as `platform/mi50-arm`; CI verifies the gitlink and initialized submodule SHA.

- [x] Establish repository instructions and a documentation-only baseline.
- [x] Record the target architecture and explicit non-qualification status.
- [ ] Record the exact Orange Pi 5 Plus hardware revision, firmware/U-Boot revision, PCIe adapter, cable, PSU, and MI50 board/VBIOS identifiers.
- [ ] Collect board schematic and device-tree PCIe topology; identify the active root port, lane width, maximum link speed, and address windows.
- [ ] Capture PCIe configuration/resource data from a known-good boot with the MI50 attached.
- [ ] Verify the exact MI50 32 GB board variant, PCI device/subsystem IDs, VBIOS identity, and cooling/power requirements.

## Phase 1 — PCIe and kernel feasibility

- [ ] Validate link training and stability at the negotiated speed/width.
- [ ] Validate all endpoint BARs, including 64-bit and prefetchable windows; record any firmware or kernel resource reassignment.
- [ ] Confirm MSI/MSI-X operation and DMA/IOMMU behavior.
- [x] Verify current upstream Armbian Orange Pi 5 Plus board metadata and confirm the vendor kernel target is advertised; CI rechecks the moving upstream branch at a recorded SHA.
- [x] Select and pin the Armbian framework, vendor kernel source, U-Boot source, and initial desktop/release combination.
- [x] Add a board/vendor-scoped Armbian custom kernel-config hook requesting AMDGPU as a module, HSA/KFD, PCI MSI, and PCIe AER; add final-.config validation and fixture tests.
- [x] Select Ubuntu's `linux-firmware-amd-graphics` package for the Orange Pi 5 Plus vendor image; verify its Resolute file list includes the pinned driver's Vega 20 firmware names.
- [ ] Build the image and verify the firmware files are present and load successfully on the actual target.
- [x] Run the pinned kernel's actual `olddefconfig` in CI and validate the resolved AMDGPU/KFD/PCIe/SMMU/firmware-loader options.
- [x] Confirm the pinned-source ARM64 kernel/Image/module cross-build completes in CI; exact-head run 50006586216 built the ARM64 Image and `amdgpu.ko`.
- [ ] Test driver binding, firmware loading, render-node creation, reset/recovery, and sustained stability on the physical target.

## Phase 2 — Graphics and compute capability

- [ ] Verify Mesa/RADV Vulkan device enumeration and a real Vulkan workload on the MI50.
- [ ] Verify PRIME/offload behavior independently from Vulkan ICD selection.
- [ ] Test KFD discovery, `rocminfo`, HIP runtime initialization, memory allocation, queue creation, and actual kernel execution as separate gates.
- [ ] If official ROCm ARM64 support is unavailable for the chosen stack, document the exact unsupported boundary and evaluate a narrowly scoped community build without representing it as vendor-supported.
- [ ] Build and test llama.cpp backends independently (Vulkan first; HIP only if the complete stack is proven).
- [ ] Establish CPU fallback and deterministic device selection.

## Phase 3 — Gaming and desktop integration
- [ ] Add a reviewed downstream VexRock overlay contract to the `mi50-arm` image builder; VexRock owns gaming packages/configuration while the core owns kernel, AMDGPU/KFD, firmware, coherency, and shared ROCm/Vulkan platform integration.

- [ ] Validate the RK3588 iGPU desktop path without the MI50.
- [ ] Validate MI50 display output only if the exact flashed VBIOS and board wiring support it.
- [ ] Test Gamescope, xemu, FEX, and any Proton/Wine path individually; record architecture/thunk requirements and limitations.
- [ ] Remove unsupported or stale package sources and avoid unpinned installer scripts.
- [ ] Keep user-owned BIOS/ROM/ISO provisioning separate from the image build.

## Phase 4 — Reproducible image and CI

- [x] Pin the Armbian framework, vendor kernel, and U-Boot source revisions; record the initial stock desktop/release profile.
- [x] Add a board/release/family-scoped, idempotent `customize-image.sh` hook and fixture tests; install only the non-spoofing `HSA_USERPTR_FOR_PAGED_MEM=0` interactive-shell profile. Do not set experimental RADV flags or PCIe/IRQ/zram tuning defaults.
- [x] Add CI for Bash syntax, ShellCheck, script smoke tests, GitHub Actions linting, current and pinned Armbian board metadata, build-profile tests, build-preflight tests, and AMDGPU/KFD config-hook fixture tests; run script checks on x64 and native ARM64 GitHub-hosted runners.
- [x] Add the pinned kernel `olddefconfig` job and validate the resolved final `.config`; keep full image builds separate from the light CI path.
- [x] Add a pinned-source AArch64 kernel/Image/module cross-build after the Kconfig job; CI asserts the AMDGPU module artifact is produced.
- [ ] Integrate the VexRock image build with the pinned `mi50-arm` image builder through a reviewed, hash-verified downstream overlay contract. Keep Armbian/kernel/firmware source pins owned by the shared core rather than introducing a competing VexRock AMDGPU/KFD stack.
- [ ] Publish build manifest, checksums, SBOM/package inventory, and test report.
- [ ] Keep physical PCIe, graphics, compute, thermals, and application qualification as explicit hardware test requirements.

## Release criteria

A release must not be described as MI50-supported until the exact target has passed PCIe enumeration/resource assignment, AMDGPU binding, Vulkan workload, and (if claimed) KFD/HIP compute execution. Gaming/emulation claims require application-specific tests. Any CI or emulation evidence must be labelled as such.


## Licensing and provenance

**Status: inventory started; no root license has been adopted.** Apache-2.0 is proposed only for cleared VexRock-authored build tooling, diagnostics, tests, documentation and original image customization glue. The Armbian/Linux/U-Boot patch and Rockchip DDR inputs retain their upstream GPL/custom-agreement terms. See [LICENSING.md](LICENSING.md) and [THIRD_PARTY_INVENTORY.md](THIRD_PARTY_INVENTORY.md). Do not add bulk SPDX/REUSE metadata or package proprietary firmware before contributor rights and exact source/redistribution terms are confirmed.
