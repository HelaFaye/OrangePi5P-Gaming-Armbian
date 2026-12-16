# Implementation plan

## Phase 0 — Establish evidence and constraints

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
- [ ] Select Armbian board configuration and kernel branch based on current upstream source and the required peripherals.
- [ ] Build AMDGPU as a module and verify required DRM/KFD options against the selected kernel source.
- [ ] Test driver binding, firmware loading, render-node creation, reset/recovery, and sustained stability on the physical target.

## Phase 2 — Graphics and compute capability

- [ ] Verify Mesa/RADV Vulkan device enumeration and a real Vulkan workload on the MI50.
- [ ] Verify PRIME/offload behavior independently from Vulkan ICD selection.
- [ ] Test KFD discovery, `rocminfo`, HIP runtime initialization, memory allocation, queue creation, and actual kernel execution as separate gates.
- [ ] If official ROCm ARM64 support is unavailable for the chosen stack, document the exact unsupported boundary and evaluate a narrowly scoped community build without representing it as vendor-supported.
- [ ] Build and test llama.cpp backends independently (Vulkan first; HIP only if the complete stack is proven).
- [ ] Establish CPU fallback and deterministic device selection.

## Phase 3 — Gaming and desktop integration

- [ ] Validate the RK3588 iGPU desktop path without the MI50.
- [ ] Validate MI50 display output only if the exact flashed VBIOS and board wiring support it.
- [ ] Test Gamescope, xemu, FEX, and any Proton/Wine path individually; record architecture/thunk requirements and limitations.
- [ ] Remove unsupported or stale package sources and avoid unpinned installer scripts.
- [ ] Keep user-owned BIOS/ROM/ISO provisioning separate from the image build.

## Phase 4 — Reproducible image and CI

- [ ] Pin Armbian framework and external source revisions.
- [ ] Implement idempotent Armbian customization hooks with shell linting and fixture tests.
- [ ] Add CI for static validation, configuration checks, and cross-builds where feasible.
- [ ] Publish build manifest, checksums, SBOM/package inventory, and test report.
- [ ] Keep physical PCIe, graphics, compute, thermals, and application qualification as explicit hardware test requirements.

## Release criteria

A release must not be described as MI50-supported until the exact target has passed PCIe enumeration/resource assignment, AMDGPU binding, Vulkan workload, and (if claimed) KFD/HIP compute execution. Gaming/emulation claims require application-specific tests. Any CI or emulation evidence must be labelled as such.
