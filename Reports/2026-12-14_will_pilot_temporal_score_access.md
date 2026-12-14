# Verify the declared access order for paired temporal scores

14 December 2026 · [Starting main `49803ce1b80c06944b93a97248f5c1a8c5707631`](https://github.com/will-s-hart/rsv-seasonality/commit/49803ce1b80c06944b93a97248f5c1a8c5707631) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The [paired numerical receiver](2026-12-13_will_pilot_paired_numerical_scores.md) verifies the two predictions, common outcomes and weekly log masses. Its inputs include no timestamps. A valid numerical receipt can therefore accompany a declaration that places one role's distribution pin after the other role first opened the scoring observations. The temporal access checker verifies the declaration against the same paired numerical receipt and approved freeze settings, using independently supplied digests for all three records. The checker requires both distribution pins before the earliest declared access and matches each role's prediction, producer, distribution, scores and scorer to the receipt. [Command and field definitions](../notes/pilot/pilot-geographic-holdouts.md#verify-the-declared-temporal-score-access-order)

## Verification

A fully synthetic four-location panel generated 414 common temporal weeks. The existing paired receiver verified 828 weekly log masses, and the new checker accepted a declaration linked to that generated receipt. The synthetic NB2 and binomial zero-count masses used their direct formulas, with distinct parameters for the two roles. Both roles' bindings were recovered exactly.

The numerical receipt remained valid when the access declaration changed. The access check rejected a comparison distribution pin one minute after the baseline's first access and a pin at the same second. It also rejected prediction publication before the freeze or at observation export, access before export, scoring before access, incorrectly ordered distribution pins, missing actors, non-UTC text, stale pins, and newly pinned declarations that swapped role files or named different outcomes. The CLI emitted no receipt for premature access. All seven focused tests and 351 Python fixtures passed. Julia 1.11.2 loaded the package and passed all 26 test sets. The new documentation links and Git whitespace check passed.

```sh
python3 -B -m unittest discover -s scripts -p 'test_verify_pilot_temporal_score_access.py'
```

The established settings and dated events are still needed for the empirical run. Torkel can supply the actual producer, distribution and scorer records and dated publication evidence. Will can verify the export and declaration against those artifacts and check the access evidence with delivery review. The jointly approved freeze, the numerical prediction-to-distribution mapping and all eligibility decisions remain outstanding. The rehearsal used generated counts and required no released evaluation observations. [Freeze packet](../notes/pilot/pilot-freeze-packet.md)
