# VexRock third-party source and license inventory

**Review date:** 2026-12-17  
**Reviewed default branch:** `main@1e9b4842263510aff28587bd736d6241b2aece02`  
**Project name:** VexRock (repository slug remains `OrangePi5P-Gaming-Armbian`)  
**Purpose:** source/provenance ledger; not a complete image SBOM or distribution notice bundle.

## Armbian build baseline (open PR #1)

The candidate Armbian desktop/kernel baseline in PR #1 records these immutable inputs:

| Component | Repository | Pinned revision | License treatment |
|---|---|---|---|
| Armbian build framework | [armbian/build](https://github.com/armbian/build) | `906a5aed259d29c20329a098445dbfe31d094e78` | GPL-2.0 |
| RK35xx kernel tree | [armbian/linux-rockchip](https://github.com/armbian/linux-rockchip) | `ca8deded5f725d8079cbb1520d50a8765c49f7ab` | Linux kernel default GPL-2.0-only; inspect individual file exceptions |
| U-Boot | [radxa/u-boot](https://github.com/radxa/u-boot) | `39cd993e5d6296635438e84f4576b3a9bf76f86e` | U-Boot default is GPL-2.0-or-later, with per-file exceptions; inspect actual selected files |
| Orange Pi 5 Plus board config | Armbian build framework | SHA-256 `207f793cadd8fc9812ca005d4e39f8ebf9befb1f25402f2da322215ccda9329e` | Configuration within GPL-2.0 framework; retain upstream origin |

The new patch `userpatches/kernel/rk35xx-vendor-6.1/0001-drm-amdgpu-pass-client-id-to-scheduler.patch` modifies Linux AMDGPU source to pass DRM client IDs to scheduler jobs. Treat it as a GPL-2.0-only kernel-derived patch, not as VexRock Apache-2.0 code. The upstream commit referenced by its patch is Linux commit `2956554823cedb390b7ec4534afa898176317638`; retain the pinned kernel source and patch context.

## Shared platform core

VexRock consumes [HelaFaye/mi50-arm](https://github.com/HelaFaye/mi50-arm) as the shared RK3588/MI50 core. VexRock owns the distro-specific Orange Pi 5 Plus image, boot-chain choices and overlays. Do not duplicate or relicense the shared core. Refer to the MI50 repository's `CREDITS.md` and `docs/PATCH-PROVENANCE.md` for its detailed Linux, Armbian, ROCm and community-source ledger.

## Rockchip DDR inputs (open PR #3)

| Material | Exact pin | License / restriction | Handling |
|---|---|---|---|
| DDR binary from Armbian's Rockchip firmware repository | [armbian/rkbin](https://github.com/armbian/rkbin) commit `98f106532c684c1741c10d027566bfd3662a4698`; Git blob `c6288879fb6e1af8d4354d5a82854bc26fc5452a` | Rockchip Binary Software License Agreement (`LICENSE.TXT`) | Binary-only distribution; not standalone; permitted conjunction with platforms incorporating Rockchip ICs; no modification; include agreement with allowed distribution. |
| Extractor `tools/ddrbin_tool.py` | [rockchip-linux/rkbin](https://github.com/rockchip-linux/rkbin) commit `3e288fe814e059dd06833495f845cab04ac20a5c`; Git blob `745a50063c6761ff6a4e4f153b0079db85465d62`; adjacent `LICENSE` blob `f62330155a581ea22aed1c41ce9ca32eed23164f` | Separate custom Rockchip source license; no conventional SPDX identifier | The exact license grants non-exclusive use, copy, distribution, source modification (if part of the Software) and sublicensing; it prohibits decompilation/reverse engineering/disassembly and removal or obscuring of notices. Currently CI-only/external. If vendored or redistributed, retain the exact upstream license and notices and verify file scope. |

These are different licensing situations. The extractor's custom source license is not the DDR binary agreement. PR #3 verifies pinned Git blob identities and performs read-only extraction; it does not modify the binary, build an image or qualify RowHammer mitigation.

## Other image inputs

- **AMD graphics firmware:** PR #1 selects Ubuntu's `linux-firmware-amd-graphics` package for the scoped target. Package selection does not make individual firmware blobs Apache-2.0. Review the exact package version, package copyright/DEP-5 metadata and each firmware file's notice before redistribution.
- **Armbian packages and Debian/Ubuntu base:** every binary package keeps its own license and copyright/notice information.
- **BL31, SPL, DDR, U-Boot and trusted firmware:** track each binary, source repository, hash and license/contract independently.
- **Gaming/emulation assets:** VBIOS, console BIOS, firmware, ROMs, game images and user-supplied copyrighted payloads are not licensed by VexRock and are not to be bundled by the automated build.
- **MI50 firmware/VBIOS:** do not copy proprietary GPU firmware or flashed VBIOS images into this repository.

## Release inventory required

For an actual image, retain at least: source URL, immutable commit/tag, file/blob SHA, package name/version, SPDX expression or named custom agreement, copyright/license-file path, patch modifications, whether shipped or build-only, artifact path and hash. Include full license texts/required agreements in the final notice bundle where redistribution is allowed.

No image has been built by the reviewed `main` baseline, so this register is not a generated SBOM. A passing parameter-extraction CI workflow is not proof of binary redistribution permission or hardware safety.


## 2026-12-17 verification addendum — pinned upstream license texts

The exact license files at the recorded source pins were fetched and checked:

| Source and path | Exact evidence | Finding |
|---|---|---|
| `armbian/build@906a5aed259d29c20329a098445dbfe31d094e78/LICENSE` | Git blob `d7f105139782ab695d86613e343916f7372f4ac0` | Full GNU GPL version 2 text. This corrects the path reference: the file is `LICENSE`, not `COPYING`. |
| `armbian/linux-rockchip@ca8deded5f725d8079cbb1520d50a8765c49f7ab/COPYING` | Exact pinned file | States `GPL-2.0 WITH Linux-syscall-note`; other file-specific licenses and exceptions still apply. |
| `radxa/u-boot@39cd993e5d6296635438e84f4576b3a9bf76f86/Licenses/README` | Git blob `5ad921ddfc9a5b231fbd8356eb9f4eeb9570a3c0` | U-Boot describes GPL version 2 as the default, with most code optionally under later GPL versions and per-file exceptions. Inspect every selected file. |
| `armbian/rkbin@98f106532c684c1741c10d027566bfd3662a4698/LICENSE.TXT` | Binary blob `c6288879fb6e1af8d4354d5a82854bc26fc5452a`; license text fetched at the same commit | Binary agreement restricts distribution to binary form, bars standalone distribution and modification/reverse engineering, permits distribution only with platforms incorporating Rockchip ICs, and requires a copy of the agreement. This is distinct from the extractor's source license. |
| `rockchip-linux/rkbin@3e288fe814e059dd06833495f845cab04ac20a5c/LICENSE` | Adjacent license in the same pinned repository | Separate custom source grant permits use/copy/distribution and modification of source code included in the Software, and sublicensing of such modifications; it prohibits reverse engineering/disassembly and removal/obscuring of notices. It is not a standard SPDX license. |

The root Armbian framework license does not replace file-level licenses in Linux, U-Boot, firmware, packages or nested dependencies. The DDR binary agreement and extractor source license must not be conflated. The source extractor remains external in the reviewed VexRock workflow; no extractor or DDR binary is copied into this repository by this documentation update.


## 2026-12-17 contributor-history spot-check

The current `main` commit-history endpoint returned 26 commits for the repository (requesting up to 100); all 26 list the GitHub author login `HelaFaye`. The path-specific histories returned two entries for `scripts/` and four for `tests/`, all with the same login. No non-`HelaFaye` author login or `Co-Authored-By` trailer was found in those checked main-history entries.

This is useful authorship evidence for the proposed VexRock-owned scope, but it is not proof of copyright ownership, a rights assignment, or complete provenance for the still-open board/image dependency PRs. Confirm the human author and rights holder for all project-owned changes, then separately audit PR #1/#2/#3 source-derived content, Armbian hooks, board configuration and binary inputs before issuing a root Apache-2.0 license. This history check does not alter the GPL/U-Boot/Rockchip classifications above.


**Pull-request head references reviewed 2026-12-17:** PR #1 `0a1351fc58769e201573ba197b4a4b75dcf11c1a`; PR #2 `83b19ff9747805698e4143484770e557e0f9a542` (stacked on PR #1); PR #3 `2cb364f1711d40fe919a53c975413311d075aee1`. Recheck the live PR head before any merge or release inventory.
