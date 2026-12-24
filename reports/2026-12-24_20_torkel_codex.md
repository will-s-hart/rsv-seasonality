**Ready for review**

# M7 C5 climate slopes across the four location omissions

[M7 #626, item 5](https://github.com/will-s-hart/rsv-seasonality/issues/626) · Base `main` at `fdce50b` · Source `9034a6888545586160c1e21f8bceb4829c15ac94` on `torkel/2026-12-24-m7-c5-slope-table`. Review the [seven-row table](2026-12-24_18_torkel_codex.md#empirical-sensitivity-analysis-post-hoc) and [revised summary](../notes/results.md#m7-checks-behind-the-papers-claims) in one PR.

**What would weaken the claim?** Under [C5](../notes/pilot/pilot-manuscript-checks.md#c5-climate-slopes), a reversal without Okinawa weakens any claim about the direction of the humidity response. Whether the 3.00-log-unit profile region includes the origin is a separate test of the evidence for a weather response in [#635](https://github.com/will-s-hart/rsv-seasonality/pull/635).

**Empirical sensitivity, post hoc.** Only omitting Okinawa reversed the specific humidity slope at fixed temperature, from +0.01972 to −0.00791 log units of daily reproduction potential per g/kg. The summary now gives each of the other three estimates alongside it. They ranged from +0.02036 without HHS Region 1 to +0.02270 without HHS Region 5. The sign therefore depends on the training panel. These refits cannot isolate a local effect in Okinawa.

**Reproduction.** From the repository root, this Bash command runs the [published calculation](2026-12-24_18_torkel_codex.md#reproduce-the-table) and compares its output with the table.

```bash
set -eo pipefail
file=reports/2026-12-24_18_torkel_codex.md
sed -n '/^using TOML, Printf$/,/^JL$/p' "$file" | sed '$d' |
  julia --startup-file=no --project=. - | diff -u <(grep '^|' "$file") -
```

Julia 1.13.5 reproduced all seven rows exactly. Five use pinned training fits and two quote the [country estimates](2026-12-19_will_country_linear_pooling.md#training-and-interpretation) at published precision. No model was refitted or scored and no 2018–2019 outcomes were used. `make docs PYTHON="python3 -B"` and `git diff --cached --check` passed in a disposable Git copy.

**Next action.** The table is ready for independent review. C5 also requires the profile on `main`. The [queue](../notes/analysis-plan.md#queue) opens methods after [outline #630](https://github.com/will-s-hart/rsv-seasonality/pull/630) merges and response shape after both the outline and C5.

Run: 2026-12-24 17:35

## Publication record

Starting commit `9034a6888545586160c1e21f8bceb4829c15ac94`.

Documentation/data-only change. Public-path, text, and Git whitespace checks passed.

Published on branch `torkel/2026-12-24-m7-c5-slope-table` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-24-m7-c5-slope-table?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-24_20_torkel_codex.md`
