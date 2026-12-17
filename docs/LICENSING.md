# VexRock licensing policy and implementation status

**Project name:** VexRock  
**Repository:** `HelaFaye/OrangePi5P-Gaming-Armbian` (repository slug retained)  
**Review date:** 2026-12-17  
**Reviewed baseline:** `main@1e9b4842263510aff28587bd736d6241b2aece02`  
**Status:** recommendation/inventory only; no root project license is in force.

## Recommendation

Use **Apache-2.0** for clearly identified VexRock-authored build tooling, read-only diagnostics, tests, documentation and original image-customization glue. This is a proposed scope, not a license grant. Verify contributor and rights-holder provenance before adding a root `LICENSE` or SPDX tags.

VexRock is the Orange Pi 5 Plus Armbian distribution. It consumes the shared `mi50-arm` platform core, but owns its board-specific Armbian build hooks, U-Boot/DDR/BL31 selection, image composition and distribution policy. Do not put VexRock-specific distro packaging into `mi50-arm` or treat the two projects as one license scope.

## Path-level scope map

| Path / file class | Proposed classification | Qualification |
|---|---|---|
| `scripts/collect-hardware-report.sh`, `scripts/validate-armbian-board-config.sh` | Apache-2.0 candidate | Original VexRock diagnostic/validation scripts; verify authorship history. |
| `tests/**` | Apache-2.0 candidate where original | Review fixtures and any copied source snippets independently. |
| `docs/**`, `README.md`, `AGENTS.md` | Apache-2.0 candidate for original prose | Identify quoted/copied excerpts and retain their source licenses. |
| Open PR #1 `userpatches/kernel/**/0001-drm-amdgpu-pass-client-id-to-scheduler.patch` | GPL-2.0-only kernel-derived patch | Not part of reviewed `main`; if merged, preserve Linux licensing and provenance. |
| Open PR #2 customization hook and overlay | Apache-2.0 candidate for original VexRock glue | It uses documented Armbian hooks; Armbian framework code itself remains GPL-2.0. |
| Open PR #3 CI extractor and binary input | Two different Rockchip licenses | Keep extractor and binary external; do not bundle them based on project license. |
| Downloaded firmware, boot blobs, OS packages and user-supplied payloads | Per-file/package license | Never implied to be Apache-2.0 by the VexRock root license. |

This is not yet a REUSE-compliant inventory. No `.reuse/dep5` or bulk SPDX identifiers are added while contribution/rights clearance and candidate PR review remain open.

## Current open PR scope (not merged into reviewed main)

- [PR #1](https://github.com/HelaFaye/OrangePi5P-Gaming-Armbian/pull/1), candidate head `0a1351fc58769e201573ba197b4a4b75dcf11c1a`: pinned Armbian/kernel/U-Boot baseline and AMDGPU scheduler API compatibility patch. That patch modifies Linux AMDGPU source and must retain GPL-2.0-only terms.
- [PR #2](https://github.com/HelaFaye/OrangePi5P-Gaming-Armbian/pull/2), head `83b19ff9747805698e4143484770e557e0f9a542`: target-scoped customization script and overlay. Keep project-authored glue separate from Armbian framework source.
- [PR #3](https://github.com/HelaFaye/OrangePi5P-Gaming-Armbian/pull/3), head `2cb364f1711d40fe919a53c975413311d075aee1`: read-only DDR binary audit. It downloads separately pinned Rockchip assets, verifies Git blob identities, and extracts parameters. It does not modify or package the binary.

Recheck exact PR heads and changed-file lists before merge. PR #2 is stacked on PR #1; do not rebase/merge it as though it were independent.

## Licensing gates

1. Verify all commit/PR contributors and rights in VexRock-authored paths.
2. Preserve GPL-2.0-only on the kernel patch, if accepted.
3. Track Armbian, Linux, U-Boot and Rockchip inputs at immutable revisions with exact license-file paths and artifact hashes.
4. Do not redistribute Rockchip DDR firmware except within the exact binary agreement's allowed platform context and with the agreement supplied.
5. Keep Rockchip's extractor source under its separate custom license. The exact pinned text grants non-exclusive use, copying, distribution, source modification (if source is part of the Software) and sublicensing; it prohibits decompiling, reverse-engineering or disassembling the Software and removing/obscuring notices. Preserve the exact license and notices on redistribution; do not invent an SPDX identifier.
6. Record Ubuntu AMD firmware package and each firmware file's actual license.
7. Generate image-derived SBOMs and notices after a complete build; the present repository has no image or full artifact SBOM.

No root license or firmware binaries are introduced by this documentation change. This record is technical provenance, not legal advice.


- [PR #5](https://github.com/HelaFaye/OrangePi5P-Gaming-Armbian/pull/5), head `258b0b9bb096fb352600a93da3f37ae6b67e00ae`: documentation-only contributor-attribution spot-check. Its Git metadata is provenance evidence, not proof of copyright ownership or assignment.
