---
name: kimi-audit
description: Use for whole-repo or current-system read-only audits when the user wants the saved Kimi 3.1 Pro report format. Applies to requests to find missed faults, risks, or improvements and report findings in that audit structure.
---

# Kimi audit report format

Use this saved Kimi 3.1 Pro format instead of the `ponytail-audit` report
headings. Keep the audit read-only unless the user separately asks for fixes.

Prioritize correctness, safety, data loss, load, tests, speed, and lean code.
Report only concrete findings with exact `file:line` evidence, a real failure
case, and the smallest complete fix. Rank the most important findings first.
Do not report a documented accepted decision unless current evidence contradicts
it, and do not pad the report with style preferences.

## Required output structure

Start with:

```markdown
## Audit scope

Read-only review at HEAD `<short-sha>`, prioritizing `<host or paths>`. No files
were changed; no Nix evaluation, build, activation, or other state-changing
command was run.
```

Then use this exact structure:

```markdown
## Ranked findings

### 1. High — <short finding title>

**Evidence:** `<absolute/path/file:line-range>` and any relevant pinned source.

<One short paragraph explaining the mechanism.>

**Failure case:** <concrete input, state, or sequence that causes the harm.>

**Smallest fix:** <the smallest complete change that removes the failure mode.>

---

### 2. Medium — <short finding title>

Repeat the same four parts for every finding. Use `High`, `Medium`, `Low`, or
`Informational drift` severity after the number. Omit empty severity levels.

## Good protections observed

- <Protection with file:line evidence.>

## Explicitly unchecked

- <Area not inspected or behavior not executed, plus why.>

No files changed. The largest residual risks are <one or two concrete risks>.
```

Keep headings and bold labels exactly as above: **Evidence:**,
**Failure case:**, **Smallest fix:**, **Good protections observed**, and
**Explicitly unchecked**. Use `---` between numbered findings. Finish with the
one-line no-files-changed and residual-risk statement.
