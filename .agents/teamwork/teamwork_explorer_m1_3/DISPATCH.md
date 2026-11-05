# Dispatch: Explorer M1.3 — Notch Geometry Math & Test Compatibility

## Task Assignment
Formulate the exact geometry math in `NotchGeometry.swift` and audit test suite compatibility:
1. Exact geometry calculations:
   - On physical notch screens: calculate `notchWidth` and `notchHeight` accurately from `auxiliaryTopLeftArea` / `auxiliaryTopRightArea`.
   - Prevent expanded card occlusion: ensure `targetY = (screen.frame.maxY - notchGeometry.notchHeight) - targetHeight - 6.0` on notch screens, and `screen.visibleFrame.maxY - targetHeight - 8.0` on non-notch screens.
   - For non-notch screens, define clean compact pill dimensions (`compactPillWidth: 210.0`, `compactPillHeight: 32.0`). Maintain `collapsedWidth = 360.0` or backwards-compatible properties where required by existing tests.
2. Audit `Tests/EmpiricalTests/Milestone7AppleMusicAndDynamicIslandTests.swift` and `Tests/EmpiricalTests/Milestone8AtollDynamicIslandTests.swift`:
   - Identify which assertions depend on `NotchGeometry` properties or `DynamicIslandWindowController`.
   - Ensure the new 3-tier state and adaptive non-notch layout either preserve existing assertions or recommend precise updates to those tests.

## Required Reading
- `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/ORIGINAL_REQUEST.md`
- `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_orchestrator_2/PROJECT.md`
- `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_explorer_survey2_1/handoff.md`

## Deliverable
Write your detailed report to `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_explorer_m1_3/handoff.md`.
Include concrete math formulas, code snippets, and exact test compatibility guidance.

## 2026-11-04T05:49:06Z
You are a read-only exploration agent.
Your working directory is: /Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_explorer_m1_3/
Read /Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/ORIGINAL_REQUEST.md, /Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_orchestrator_2/PROJECT.md, and /Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_explorer_m1_3/DISPATCH.md before starting.
Investigate `NotchGeometry.swift` and audit `Milestone7AppleMusicAndDynamicIslandTests.swift` and `Milestone8AtollDynamicIslandTests.swift`. Formulate the exact geometry math and test compatibility requirements.
Write a structured technical report with ready-to-implement Swift code to /Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_explorer_m1_3/handoff.md.
Send a message back to caller when complete.
