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


## 2026-12-17 — VexRock licensing and source inventory

The project name is VexRock; repository slug remains `OrangePi5P-Gaming-Armbian`. Added a scoped licensing policy and third-party source inventory on a documentation-only branch. Apache-2.0 is proposed only for original VexRock tooling/docs/tests after rights clearance. Open PR #1's AMDGPU scheduler patch is kernel-derived GPL-2.0-only; PR #2's hook/overlay is an Apache candidate; PR #3's DDR blob and extractor have separate Rockchip terms. The Armbian build, kernel and Radxa U-Boot pins are recorded in the inventory.

No root license, SPDX tags, `.reuse/dep5`, firmware binary or DDR binary was added. PRs #1-#3 remain unmerged in the reviewed main baseline. No image build, firmware modification, board boot or hardware qualification is claimed. Remaining work: review contributor rights, verify exact Rockchip agreement coverage, inventory AMD firmware/package notices, and generate an SBOM/notice bundle from an actual image.


## 2026-12-17 — licensing baseline and branch-reference refresh

Refreshed VexRock's licensing policy and third-party inventory to identify current `main@1e9b4842263510aff28587bd736d6241b2aece02`. Updated the implementation PR references: PR #1 `0a1351fc58769e201573ba197b4a4b75dcf11c1a`, PR #2 `83b19ff9747805698e4143484770e557e0f9a542` (stacked on #1), and PR #3 `2cb364f1711d40fe919a53c975413311d075aee1`. The contributor-history follow-up PR #5 merged at `20deed89e6009b6995acabb7a553b969e47d6aa3`; exact-head CI run [50035808324](https://github.com/HelaFaye/OrangePi5P-Gaming-Armbian/actions/runs/50035808324) passed. Apache-2.0 remains a candidate only for cleared VexRock-authored tooling/docs/tests and original image glue; Armbian, Linux, U-Boot, Rockchip DDR and extractor terms remain independent. No root license, image, firmware binary, SBOM or notice bundle was added.


## 2026-12-17 — separate license conditions and CI closeout

The VexRock licensing document now separates the proposed Apache-2.0 scope for cleared VexRock-owned code from Armbian GPL-2.0, Linux GPL-2.0-only kernel patch work, U-Boot per-file license conditions, the Rockchip DDR binary agreement, the extractor's separate custom source license, and independent firmware/package conditions. The VexRock distro and shared `mi50-arm` core remain separate license scopes.

Documentation closeout PR #6 head `9227fc649d78b8ce6e3cb551cfeb22f8ad8e4c5e` passed all four CI jobs in [50039188479](https://github.com/HelaFaye/OrangePi5P-Gaming-Armbian/actions/runs/50039188479): live Armbian board metadata, native ARM64 script checks, x64 script checks, and workflow lint.

Implementation PR descriptions #1–#3 now state their relevant license boundaries. PR #1's kernel patch remains GPL-derived; PR #2's original hook/overlay is an Apache candidate only after rights clearance; PR #3 keeps the DDR binary and separately licensed external extractor out of the repository. These PRs remain unmerged. No root license, firmware/DDR binary, image SBOM, or release notice bundle was added.
