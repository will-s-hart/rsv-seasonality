# Hokkaido’s contribution to the equality penalty spans four training years

11 December 2026 · Starting main `50b69589de74d9ca2143550a1480ca4233565767` · [Climate identifiability #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

Hokkaido contributed positively to the reduction in the country-equality penalty in every training year under both opening-history bounds. Its largest annual contribution was 29.03% of its own four-year total. HHS Region 5 showed a different pattern, with large opposing contributions in 2015 and 2016 under both bounds. The joint annual contribution was negative in 2015 and positive in the other three years. These sums unpack the exact saved four-location receiving scores behind Torkel’s aggregate diagnostic. [Torkel’s diagnostic](https://github.com/will-s-hart/rsv-seasonality/blob/a9d3a08014f7cb43e283d2dd7aaa9e0fbc1610f3/Reports/2026-12-11_2_torkel_codex.md) · [Published receiving receipts](2026-12-10_will_pilot_joint_training_scores.md)

## Annual contributions to the penalty reduction

For each native training interval, subtract the binomial fit’s log mass from the beta-binomial fit’s log mass at country equality (index 1), then subtract the same difference at the saved maxima (index 4 for both laws). The four fits within a bound use the same 830 observations. Sum by location and calendar year of the native week end. Positive values reduce the four-year equality penalty. All values are training log units.

| History bound | Year | Hokkaido | Okinawa | HHS Region 1 | HHS Region 5 | Joint |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Wide (0.020) | 2013 | +24.020 | −0.341 | +0.417 | +1.682 | +25.777 |
| Wide | 2014 | +40.461 | +3.257 | −2.997 | +14.847 | +55.568 |
| Wide | 2015 | +39.708 | +1.488 | −14.466 | −64.084 | −37.353 |
| Wide | 2016 | +35.202 | −5.518 | +1.166 | +75.143 | +105.993 |
| Narrow (0.005) | 2013 | +24.522 | −0.317 | +1.021 | +1.606 | +26.831 |
| Narrow | 2014 | +40.974 | +3.300 | −2.221 | +14.512 | +56.565 |
| Narrow | 2015 | +39.989 | +1.598 | −13.411 | −66.067 | −37.891 |
| Narrow | 2016 | +35.697 | −5.436 | +4.368 | +77.074 | +111.704 |

The unrounded joint subtotals reconcile to **149.985485846** wide and **157.209395909** narrow. Hokkaido contributes **139.391077427** and **141.181800943**, respectively. Assigning complete intervals to the year of their start instead preserves all annual signs for Hokkaido, Region 5 and the joint total. With that assignment Region 5 contributes −76.625 and +87.629 in 2015 and 2016 under the wide bound, and −78.931 and +89.877 under the narrow bound.

The selected parameters were fitted jointly across all four training years. The Japanese model retains the same NB2 observation law in both fits. Changes in Japan’s predicted means show how the paired US observation assumptions can affect the shared fit. The receiving runs retain the wide binomial equality gradient flag (`3.62e-3`) and the narrow beta-binomial grid maximum flag (`1.36e-4`), both above `1e-4`. The decomposition uses saved training masses. Year-specific re-estimation, held-out scoring and the joint freeze remain separate work. [Japan score receipts](2026-12-10_will_pilot_japan_profile_scores.md) · [Optimizer diagnostics](2026-12-10_will_pilot_profile_start_receipt.md)

## Replay

Run this once per receiving history bound. Set `PANEL` to the released staged pilot directory, `RUN` to the corresponding receiving run, and `RUN_SHA` and `RECEIPT_SHA` from the published receiving table. Set `RECEIPT` to the local JSON output path. The verifier recomputes the paired weekly scores on the released training observations. The annual grouping uses the saved masses in its hash-verified members. An independent SQLite calculation aggregated each fit by location and year before differencing and reproduced all 32 subtotals. [Run and receipt hashes](2026-12-10_will_pilot_joint_training_scores.md#reproduce)

```sh
python -B scripts/verify_pilot_joint_profile_scores.py "$PANEL" "$RUN" \
  --run-sha256 "$RUN_SHA" > "$RECEIPT"
PYTHONPATH=scripts python -B - "$RUN" "$RECEIPT" "$RECEIPT_SHA" <<'PY'
from collections import defaultdict
from decimal import Decimal
from hashlib import sha256
import json
from math import isclose
from pathlib import Path
import sys

from check_pilot_profile_score_provenance import read_verified
from verify_pilot_joint_profile_scores import csv_rows

directory, receipt_file = map(Path, sys.argv[1:3])
receipt = receipt_file.read_bytes()
assert sha256(receipt).hexdigest() == sys.argv[3]
profiles = {
    pair["index"]: pair["fits"] for pair in json.loads(receipt)["selected_pairs"]
    if pair["path"] == "country"
}
assert set(profiles) == {1, 4}
weights = {(1, "binomial"): -1, (1, "beta_binomial"): 1,
           (4, "binomial"): 1, (4, "beta_binomial"): -1}
by_week = defaultdict(Decimal)
coverage = defaultdict(int)
reference = 0.0
for (index, law), weight in weights.items():
    fit = profiles[index][law]
    name = f"country-{index}-{law}-reports.csv"
    masses = list(csv_rows(read_verified(directory, name, fit["reports_sha256"])))
    assert len(masses) == 830
    reference += weight * fit["exact_loglikelihood"]
    for row in masses:
        key = row["location_id"], row["week_start"], row["week_end"]
        by_week[key] += weight * Decimal(row["log_mass"])
        coverage[key] += 1
assert len(by_week) == 830 and set(coverage.values()) == {4}
assert isclose(float(sum(by_week.values())), reference, abs_tol=5e-9, rel_tol=0)
for date_label, date_field in (("week_end", 2), ("week_start", 1)):
    annual = defaultdict(Decimal)
    for key, mass in by_week.items():
        annual[key[0], key[date_field][:4]] += mass
    for (location, year), mass in sorted(annual.items()):
        print(date_label, location, year, round(mass, 9))
PY
```

Torkel can supply the two original producing bundles and rerun the separate three-location sensitivity. Will can repeat the score reconciliation on the original saved files and verify the 623 retained intervals when the three-location producing run is available. The paired nuisance model and scoring freeze remain joint decisions. [Original producing request](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7606566890) · [Three-location receiving check #272](https://github.com/will-s-hart/rsv-seasonality/pull/272) · [Pilot freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
