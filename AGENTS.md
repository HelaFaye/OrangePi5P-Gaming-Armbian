# Repository instructions

## Engineering workflow
- Read this file and the relevant project documentation before changing build logic.
- Preserve existing work. Never reset, force-push, delete branches, or overwrite files without inspecting their current state.
- Keep hardware claims evidence-based. Label static analysis, cross-builds, emulation, and hardware tests separately.
- Record source revisions, build inputs, logs, test results, and unresolved risks.
- Prefer small, reviewable commits and reproducible scripts.
- Do not flash GPU VBIOS, modify firmware, or apply persistent device settings from automated build/provisioning scripts.
- Do not bundle proprietary firmware, game BIOS files, game images, or other copyrighted payloads. Document user-supplied provisioning separately.
- For Armbian changes, follow the current upstream build framework's documented hooks and board configuration; pin external inputs where practical.
- Do not claim MI50 ROCm/HIP, Vulkan, display, or PCIe functionality until each has a test with recorded hardware and software details.

## Validation
- Run shell linting and script-level tests for changed scripts.
- Validate image customization in a disposable build environment before recommending a flash.
- Distinguish PCIe enumeration, driver binding, DRM render-node availability, Vulkan device enumeration, KFD/ROCm discovery, and actual compute execution as separate gates.
- Update `docs/PROGRESS.md` and `docs/PLAN.md` with material changes.
