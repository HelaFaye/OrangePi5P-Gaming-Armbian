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


## 2026-12-17 — RK3588 DDR baseline audit CI

- Added `.github/workflows/rk3588-ddr-audit.yml` and `scripts/audit-rk3588-ddrbin.sh` on branch `feat/rk3588-ddrbin-readonly-audit`.
- The job pins the exact Armbian RK3588 DDR binary from `armbian/rkbin` commit `98f106532c684c1741c10d027566bfd3662a4698` (Git blob `c6288879fb6e1af8d4354d5a82854bc26fc5452a`) and the Rockchip extractor from `rockchip-linux/rkbin` commit `3e288fe814e059dd06833495f845cab04ac20a5c` (Git blob `745a50063c6761ff6a4e4f153b0079db85465d62`).
- CI verifies both downloaded inputs against their Git blob object IDs, extracts the encoded RK3588 parameters using the tool's documented `-g` mode, records SHA-256 checksums, and uploads the extracted report and log.
- The extraction job is read-only. It does not rebuild/modify the DDR blob, generate an A/B image, flash media, or test physical RowHammer behavior.
- The tool guide identifies `per_bank_ref_en` and `derate_en` as RK3588 options from DDR binary V1.09; `ext_temp_ref` is not listed for RK3588. This rules out treating `ext_temp_ref` as an established RK3588 2× refresh control.
- The next gate is to review the actual extracted parameter report, establish a supported refresh-policy change and round-trip semantics, and verify the exact board DRAM topology and recovery path before proposing a hardened image.
- CI run #50008165559 passed, then the tightened baseline assertions passed in run #50008467774; the repository's general CI also passed in run #50008467909. The latter extraction artifact is [artifact 17095036104](https://github.com/HelaFaye/OrangePi5P-Gaming-Armbian/actions/runs/50008467774/artifacts/17095036104), ZIP digest `e39504ae44dfa1a6b199503e208d8f5affa2ddfc3b97b85e13e770c582749bda`. The extracted binary identifies firmware v1.20, `first_init_dram_type=8` (LPDDR4X per the guide), `per_bank_ref_en=1`, `derate_en=1`, `ext_temp_ref=0`, and `trfc_mode=0`. The extractor report has no direct `tREFI` parameter. The binary requests LPDDR4X initial training; physical DRAM identity still requires hardware/board evidence.
- Baseline SHA-256: DDR binary `4986b4711fee4a32f716fcf6e3491291f43193ded98caff7cff3e2f081b506e6`; extractor `1edfd0cbfed0f7650523d03881822015ba1301bb412629d54b2fca892eea86a7`. Artifact ZIP digest `bdc85b670f330f6ac48b257ae7b73b4867813dc9be4b0c1d1345e6318daa14d2`.
- Updated the workflow script to assert the known pinned baseline values, so unexpected upstream artifact substitution or extractor drift fails CI.
- No hardware mitigation claim is made. This successful Actions run proves input identity and parameter extraction only.


## 2026-12-17 — ARM64 QEMU validation added

- Added a second job to the VexRock-owned `.github/workflows/rk3588-ddr-audit.yml`: it runs the exact pinned extractor in an ARM64 Ubuntu 24.04 container under QEMU user-mode emulation, then uploads a separate ARM64 report.
- The existing x86_64 job now installs ShellCheck explicitly (the previous workflow invoked it without installing it) and uses the repository's established checkout action major version.
- Both jobs assert the same extracted baseline fields, including `first_init_dram_type=8`, `lp4x_freq=2112`, `ext_temp_ref=0`, `per_bank_ref_en=1`, and `derate_en=1`.
- QEMU coverage is limited to ARM64 userspace execution of the Python extractor. It cannot execute or validate Rockchip SPL/DDR firmware or model RK3588 DDR/LPDDR4X electrical behavior. No firmware is modified or booted.
- Ownership boundary recorded in VexRock `AGENTS.md`: `mi50-arm` is the shared hardware/platform core; Carbide and VexRock own separate distribution integration and boot/image policies. The VexRock-specific DDR blob selection and audit remain here.
- Previous baseline extraction CI passed on exact commit `16f3924d5c188c88270c86e7377fd87377412709` (run [50008638021](https://github.com/HelaFaye/OrangePi5P-Gaming-Armbian/actions/runs/50008638021)); the general distro CI also passed on that commit (run [50008638022](https://github.com/HelaFaye/OrangePi5P-Gaming-Armbian/actions/runs/50008638022)). The newly added QEMU job has not yet been run at this progress entry.
- No shared-core implementation was added to VexRock, and no changes were made to Carbide or OmniCortex.


### QEMU execution result — 2026-12-17

- Exact PR head `1737f0525592509dae6012bf8c0f0bdd73389162` passed both jobs in [workflow run 50009158084](https://github.com/HelaFaye/OrangePi5P-Gaming-Armbian/actions/runs/50009158084): x86_64 extraction and ARM64 Ubuntu userspace under QEMU.
- QEMU job successfully ran the same pinned Python extractor against the same verified DDR blob; it produced the same expected parameter values and the same tool/binary SHA-256 values as x86_64.
- Artifacts: [x86_64 report](https://github.com/HelaFaye/OrangePi5P-Gaming-Armbian/actions/runs/50009158084/artifacts/17095640034) and [ARM64/QEMU report](https://github.com/HelaFaye/OrangePi5P-Gaming-Armbian/actions/runs/50009158084/artifacts/17093724891).
- Follow-up improvement adds the actual userspace architecture to the report and hashes the extracted parameter file itself, enabling exact cross-architecture output comparison. That improved version is queued for a fresh exact-head run.


## 2026-12-17 — VexRock licensing and source inventory

The project name is VexRock; repository slug remains `OrangePi5P-Gaming-Armbian`. Added a scoped licensing policy and third-party source inventory on a documentation-only branch. Apache-2.0 is proposed only for original VexRock tooling/docs/tests after rights clearance. Open PR #1's AMDGPU scheduler patch is kernel-derived GPL-2.0-only; PR #2's hook/overlay is an Apache candidate; PR #3's DDR blob and extractor have separate Rockchip terms. The Armbian build, kernel and Radxa U-Boot pins are recorded in the inventory.

No root license, SPDX tags, `.reuse/dep5`, firmware binary or DDR binary was added. PRs #1-#3 remain unmerged in the reviewed main baseline. No image build, firmware modification, board boot or hardware qualification is claimed. Remaining work: review contributor rights, verify exact Rockchip agreement coverage, inventory AMD firmware/package notices, and generate an SBOM/notice bundle from an actual image.

## 2026-12-17 — pinned RK3588 DDR audit CI passed

Exact-head workflow [50009634035](https://github.com/HelaFaye/OrangePi5P-Gaming-Armbian/actions/runs/50009634035) completed successfully on PR #3:
- the x86-64 job linted and ran the read-only DDR extractor against the pinned Armbian Rockchip binary;
- the ARM64 job repeated the extraction in an Ubuntu ARM64 userspace under QEMU;
- both jobs uploaded separate baseline extraction evidence artifacts with checksums recorded by GitHub.

The two extracted artifacts are validation evidence only. This does not authorize redistributing the proprietary DDR binary, prove Rockchip agreement coverage for another platform, establish RowHammer mitigation, or qualify physical RK3588 memory safety. Do not modify or package the firmware as part of this PR.
