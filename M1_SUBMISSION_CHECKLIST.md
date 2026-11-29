# M1 — Submission Checklist (S3 Food Ordering)

Due: **29 November 2026, 23:59 Türkiye time (UTC+3)**.

## Required files

- [ ] `README.md` first line is `Scenario: S3 — Food Ordering`
- [ ] `docs/requirements.md` covers actors, tasks, assumptions and BR1–BR12 with planned enforcement
- [ ] `docs/ER/er_v1.mmd` includes entities, attributes, PKs, and cardinalities
- [ ] `docs/ER/modeling_notes.md` explains participation, weak entity, M:N with attributes, recursive relation and subtype decision
- [ ] `docs/B/b2_normalization.md` covers 1NF, keys/closures, 2NF, 3NF, BCNF, lossless and dependency preservation, and scenario extra question
- [ ] `docs/B/b3_bcnf.md` covers 3NF-not-BCNF and BCNF decomposition
- [ ] Export a readable graphical ER diagram (PNG/SVG/PDF) if the evaluator expects a drawing, not only Mermaid source

## Important limitation

B2 contains a bidirectional `EXCEPT ALL` *template*, not executed output. It requires sample tables/data to test. Do not claim that SQL was run. Check B2's lossless/dependency-preservation explanations and produce the demonstration before the final assessment if required.

## Submission steps

1. Save files, stage **only actual changed project files**, commit with a meaningful message, push to `main`.
2. `git status` should show a clean working tree.
3. Check GitHub's `main` branch contains the final M1 files.
4. **Only then** create and push tag: `git tag m1 && git push origin m1`.
5. Open the Classroom **M1** entry. Enter `https://github.com/irmdmrcn/cmpe351-food-ordering` and tag `m1`, then press **Submit** before 23:59.
6. The tagged commit is graded; later commits do not alter that tag. Submitted entry may be frozen.

## Note

This package updates ER documentation. Existing B2, B3, README and requirements files remain in your GitHub repository and should not be deleted.
