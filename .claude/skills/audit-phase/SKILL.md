---
name: audit-phase
description: End-of-phase audit of FOX DROP with parallel read-only reviewers before the next phase starts. Use when a roadmap phase's slices are all merged.
argument-hint: '<phase, such as D or L>'
---

# Audit a phase

1. Read `docs/roadmap.md` (the phase's exit criteria and slice list), the phase's slice files in `docs/slices/`, and `docs/backlog.md`.
2. Read CI's runs of `main` (`gh run list --branch main --workflow ci.yml`): a run skips the jobs its push cannot break, so for each job take the latest run in which it ran, and it must have passed there. A skipped job is not a pass. Do not repeat them here (workflow §5).
3. Start read-only reviewers in parallel (at most four), each with one dimension, the phase's slice files and its commit range on `origin/main` (`<commit before the first slice>..<last slice's commit>`, with the folders of that dimension), which replaces the branch diff of their first step; the `reviewer` runs at effort `high` and applies the full T0 list:
   - money, ledger, order states and timers (`security-reviewer`);
   - auth, scope across cities, restaurants, captains and customers, secrets, CI (`security-reviewer`);
   - correctness against the specs and their definitions of done (`reviewer`);
   - instruction files, `docs/code`, the roadmap and `REVIEW.md` against the code (`reviewer`): stale statements, rules repeated instead of enforced, `REVIEW.md` items a test now covers.
4. Verify each finding yourself. Blocking ones become fix slices (`/slice-plan`); the others go to `docs/backlog.md` with their source.
5. Write `docs/audits/<phase>-<date>.md`: the exit criteria with their evidence, the findings and what happens to each.
6. Report to the owner in Arabic and ask for a walkthrough of the real apps on staging before the next phase starts.
