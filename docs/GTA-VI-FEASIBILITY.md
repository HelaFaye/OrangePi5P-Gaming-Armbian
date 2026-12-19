# GTA VI — Xbox Series X|S feasibility

**Target decision:** local execution of the Xbox Series X|S edition. The Windows PC Wine path is generic compatibility groundwork, not the intended game target.

**Status:** research candidate identified; no VexRock Xbox runtime or game execution is qualified.

## Candidate: OpenEra

OpenEra is the most relevant public project identified for the target. It describes itself as an experimental Xbox GameCore (Series X|S) compatibility runtime. It loads an unpacked title folder containing `MicrosoftGame.config`, reimplements console system modules, translates console graphics to desktop Direct3D 12, and runs the x86-64 title code.

- Owned fork: https://github.com/HelaFaye/OpenEra (parent: https://github.com/PlutonusDev/OpenEra).
- Combined integration review: [OpenEra PR #22](https://github.com/HelaFaye/OpenEra/pull/22) is a draft containing the current PR #1–21 candidate series; its exact candidate head is now `e8bfac353779d4bb6e95e1916d9599f379332912`. The candidate includes the provider-directory guard correction, LDS atomic VDST/RTN operand semantics, explicit mask formatting and Clang-CL/lint fixes. Its exact-head Windows build and tests remain pending; it is not merged or release-qualified.
- Fork `main` baseline: `4512c123b1c4330e91daa361ebd2cc5c04b63573` (2026-12-04, `graphics: recompile graphics pipelines made from native code`), identical to the upstream commit at the time of audit.
- Current OpenEra review portfolio: [PR #1](https://github.com/HelaFaye/OpenEra/pull/1) operandless VOP1 decode/GFX10 texture validation; [PR #2](https://github.com/HelaFaye/OpenEra/pull/2) XMem default-free ownership safety; [PR #3](https://github.com/HelaFaye/OpenEra/pull/3) offline XUser/XGameSave design; [PR #4](https://github.com/HelaFaye/OpenEra/pull/4) transactional local save-store; [PRs #5–10](https://github.com/HelaFaye/OpenEra/pulls) LDS instruction lowering, local profile persistence, and graphics coverage; [PR #11](https://github.com/HelaFaye/OpenEra/pull/11) shader-cache single-flight/torn-entry repair; [PR #12](https://github.com/HelaFaye/OpenEra/pull/12) VOP3 `v_cmpx` EXEC regression; [PR #13](https://github.com/HelaFaye/OpenEra/pull/13) XAsync completion lifetime; [PR #14](https://github.com/HelaFaye/OpenEra/pull/14) wave32 logical-subwave regression; [PR #15](https://github.com/HelaFaye/OpenEra/pull/15) null XSystem analytics-output regression; [PR #16](https://github.com/HelaFaye/OpenEra/pull/16) DS_MSKOR LDS atomics (raw-register fixture correction); [PR #17](https://github.com/HelaFaye/OpenEra/pull/17) DS_CMPST LDS atomics (raw DS-field fixture correction); [PR #18](https://github.com/HelaFaye/OpenEra/pull/18) atomic byte/halfword LDS stores (raw DS-field fixture correction); [PR #19](https://github.com/HelaFaye/OpenEra/pull/19) signed/unsigned narrow LDS reads with D16 destination updates (raw DS-field fixture correction); [PR #20](https://github.com/HelaFaye/OpenEra/pull/20) atomic unsigned LDS subtraction (raw DS-field fixture correction); and [PR #21](https://github.com/HelaFaye/OpenEra/pull/21) LDS reverse-subtract, bounded increment, and bounded decrement atomics (raw DS-field fixture correction). All are open draft candidates; none is claimed merged. VexRock Windows MSVC + C++ Core Check + Catch2 jobs pin PRs #16–21 to their immutable candidate heads; exact-head results are pending.
- License: GPL-3.0. Keep the OpenEra implementation in its own repository and license scope; do not vendor it into VexRock or silently include it in VexRock's proposed Apache-2.0 scope.
- Upstream CI for the common baseline commit: https://github.com/PlutonusDev/OpenEra/actions/runs/47327138219 — all four jobs passed (compatibility docs, MSVC + C++ Core Check build/test, Clang-CL build/test, and clang-format/clang-tidy). This baseline evidence does not cover HelaFaye/OpenEra PR #1.

### Upstream constraints observed at the audited commit

- **Host platform:** Windows 10 22H2 or Windows 11, x64; MSVC v143+ or Clang-CL; Windows 11 SDK 10.0.22621+. Its CMake configuration rejects non-MSVC compilers and requires a 64-bit build. It is not an ARM64 Linux application.
- **Target:** GameCore / Xbox Series X|S first. Xbox One Era support is listed as a later goal.
- **Maturity:** the Series X|S first-title-to-menu milestone is not marked complete. The README says no commercial titles run yet; the compatibility page also contains an anonymized early title report describing startup data and empty frames before progress stops. Treat this as an early experimental observation, not a playable title or a completed milestone.
- **API coverage:** the published compatibility matrix records 110 implemented, 42 partial, and 99 missing functions. Important gaps include console user and save services, GameInput, XAudio2, parts of the GameCore runtime, DirectStorage, D3D12.x and command-list behavior. The aggregate matrix is not a game-compatibility percentage.
- **Graphics:** the project translates Xbox D3D12.x to desktop D3D12 and recompiles RDNA2 shader code to DXIL. Textures, descriptor tables, parts of shader memory access, pipeline state and presentation remain incomplete in the audited compatibility notes.
- **Packages:** the XVD/XVC parser handles header/section/region metadata for unencrypted inputs. Reading unencrypted volumes is listed as future work; encrypted packages are explicitly out of scope under its clean-room policy. OpenEra does not decrypt or unpack game packages and requires an already-unpacked title folder supplied by the user.

Primary references (audited at the immutable commit above):
- README: https://github.com/HelaFaye/OpenEra/blob/4512c123b1c4330e91daa361ebd2cc5c04b63573/README.md
- Compatibility matrix: https://github.com/HelaFaye/OpenEra/blob/4512c123b1c4330e91daa361ebd2cc5c04b63573/COMPATIBILITY.md
- Clean-room / contribution policy: https://github.com/HelaFaye/OpenEra/blob/4512c123b1c4330e91daa361ebd2cc5c04b63573/CONTRIBUTING.md
- Build constraints: https://github.com/HelaFaye/OpenEra/blob/4512c123b1c4330e91daa361ebd2cc5c04b63573/CMakeLists.txt
- Microsoft package formats: https://learn.microsoft.com/en-us/gaming/game-publishing/tutorial-xbox-managed/how-to-create-a-package

## Fit against VexRock's target

| Layer | VexRock target | OpenEra candidate | Gap |
|---|---|---|---|
| Host OS | ARM64 Linux / Armbian | Windows 10/11 | No native Linux ARM64 build |
| CPU | RK3588 AArch64 | Native x86-64 | Experimental Wine + FEX route only |
| GPU | MI50, Vega 20 / gfx906 | Desktop D3D12 host; RDNA2 console shader translation | Linux D3D12/VKD3D-Proton/Vulkan route and MI50 feature coverage untested |
| Console runtime | Xbox Series GameCore | Early GameCore compatibility layer | Many APIs are partial or missing |
| Game input/audio | Linux desktop/controller and MI50 host | GameInput/XAudio2 incomplete | Not qualified |
| Content | User-owned Xbox Series title | Unpacked title folder | No encrypted XVC support or package decryption |

A Windows x64 OpenEra binary may be tested as a process under Wine inside the FEX x86-64 guest on an ARM64 runner. That is a narrow portability experiment: successful `openera --help` or `--version` execution proves only that the executable starts. It does not prove title loading, GameCore APIs, graphics translation, Xbox services, encrypted XVC access, or GTA VI compatibility.

MI50 gfx906 is not an RDNA2 GPU. OpenEra's RDNA2-to-DXIL recompiler does not by itself establish that the translated desktop D3D12 workload will run through Wine/VKD3D-Proton on Mesa/RADV for gfx906. Required Vulkan features and an actual workload must be measured on the target.

## Safety, provenance and content boundary

- Keep OpenEra source and binaries in the owned `HelaFaye/OpenEra` repository and under its GPL-3.0 license. Do not vendor or copy its implementation into VexRock.
- Follow OpenEra's clean-room policy: use public specifications and permitted observations; do not use leaked source, private SDK material, console firmware, keys, certificates, or decompiled Microsoft binaries.
- Do not implement or automate decryption of retail XVC packages, key extraction, console security circumvention, or package bypass. Encrypted-package support is explicitly outside the candidate runtime's scope.
- Do not place game packages, executables, dumps, assets, keys, personal console data, or compatibility logs containing such material in GitHub, CI artifacts, issues, or VexRock.
- A legal, supported route to an unpacked GameCore title folder is a prerequisite. If one is not available for the retail GTA VI package, the local execution path is blocked at content acquisition; do not invent a workaround.

## CI and qualification sequence

1. Build the owned `HelaFaye/OpenEra` fork at immutable candidate commits with its supported Windows x64 toolchain and run its unit tests. VexRock tests individual candidate heads independently, rather than relying on the fork's upstream baseline CI.
2. VexRock PR #18 ([merged](https://github.com/HelaFaye/VexRock/pull/18)) corrects the Wine 9 `WINEDLLPATH` model: entries are package/search roots, while Wine appends the architecture-specific `*-windows` and `*-unix` children. The PE script validates the builtin DLLs and derives those package roots from the installed amd64/i386 package manifests. Its exact-head run [#50510263000](https://github.com/HelaFaye/VexRock/actions/runs/50510263000) passed both shell-test matrices, workflow lint, and live Armbian board metadata. However, the separate legacy OpenEra fork build pinned at `ffc3f41df928c45e1605ac642acf305b11805229` failed two LDS CTest cases, so the dependent FEX/Wine CLI job was skipped; other independent candidate jobs remained queued or in progress at the last poll. This run therefore does not validate the combined OpenEra head or demonstrate Windows-PE execution. The focused follow-up workflow now builds the exact combined candidate `94d9e20af5ddf04fd8ec5bc4037f1588d0a4b5d5` and runs the native ARM64 FEX/Wine/PE/CLI sequence. The previous exact-head run at `f15543036b4a47299fbb46667b97d756a177e121` completed its Windows build but CTest failed two translator string assertions; the next run uses the corrected mask and RTN-only destination tests.
3. If that succeeds, test an original synthetic GameCore-style PE fixture only after its `MicrosoftGame.config` format and OpenEra's test interface are verified. It must contain no proprietary or retail game content.
4. Assess whether OpenEra's Windows graphics/runtime dependencies can operate under Wine/FEX and whether a Linux/ARM64 port is realistically maintainable without copying GPL-3.0 code into VexRock's separate license scope.
5. Separately qualify the MI50 path: PCIe/BAR, AMDGPU/DRM, Vulkan enumeration, required Vulkan extensions/features, and real Vulkan workload. Then validate D3D12/VKD3D-Proton translation and the specific GameCore graphics APIs.
6. Verify a lawful, supported unpacked-title input path before any title-specific test. Only then consider the user's GTA VI game. No retail package decryption or proprietary payload in CI.
7. Report local physical hardware and title tests separately from x64 CI, ARM64 hosted CI, emulation, and static/documentation audits.

## Current result

No local GTA VI execution path is currently demonstrated. OpenEra is a concrete upstream research candidate, but its Windows x64 host assumptions, early GameCore API coverage, incomplete D3D12.x translation, MI50 graphics gap, and encrypted-package exclusion are significant blockers. The next bounded experiment is the focused exact-head workflow: build/test OpenEra `94d9e20af5ddf04fd8ec5bc4037f1588d0a4b5d5` with MSVC + C++ Core Check, then run the native ARM64 FEX guest, Wine version, built-in Windows PE, and OpenEra CLI `--help` gates in order. A successful CLI smoke would still prove process startup only; graphics, GameCore title loading, physical-board behavior, and GTA VI remain separate unqualified gates.


## 2026-12-19 — Wine 9.0 PE loader path correction

Wine 9.0 uses `WINEDLLPATH` for Unix-side builtin library search, but its PE builtin fallback separately reads `WINEDLLDIR0`, `WINEDLLDIR1`, and subsequent numbered roots, appending the architecture-specific PE directory to each. The previous candidate supplied the package roots through `WINEDLLPATH` but omitted the PE-specific environment variables; Wine consequently failed to locate `kernel32.dll` during prefix initialization. The updated smoke exports the amd64 and i386 package roots through both interfaces. It must be rerun on native ARM64 before Windows PE or OpenEra CLI startup can be claimed.
