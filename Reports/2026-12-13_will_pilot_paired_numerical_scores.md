# Verify both sets of pilot evaluation scores before reporting totals

13 December 2026 · [Starting main `d1b42c463b638f1ee744086ce4c491cc15a998d7`](https://github.com/will-s-hart/rsv-seasonality/commit/d1b42c463b638f1ee744086ce4c491cc15a998d7) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The combined receiver checks two independently pinned prediction producers and scorers against the same native intervals and released observations. It recomputes both scorers' reported weekly log masses from their declared distributions. It issues one receipt with both numerical checks and the paired location totals after both sides pass. An incorrect log mass identifies the failing role and stops the receipt, even when the supplied digest matches the changed score file. [Receiving command](../notes/pilot/pilot-geographic-holdouts.md#verify-both-numerical-scores-in-one-receipt) · [Delivery #339](https://github.com/will-s-hart/rsv-seasonality/pull/339) · [Totals #349](https://github.com/will-s-hart/rsv-seasonality/pull/349) · [Mass replay #352](https://github.com/will-s-hart/rsv-seasonality/pull/352)

## Verification

The indexed staged panel and original release receipts verified against their manifest pins. A separate filter selected complete native intervals inside 2018–2019 by target, outcome availability, test floor and recorded source flag. SciPy 1.17.0 supplied both sets of log masses at synthetic distribution parameters. Across all 42 fold and screen combinations, the receiver matched 7,443 common observation row instances and 72 paired location results. The maximum absolute discrepancy across the 14,886 individual score comparisons was `3.34e-11` log units, rounded upward. A separate calculation matched the counts, exposure, both sums and the comparison-minus-baseline total by location.

Changing one finite log mass by one unit on each side in turn, then updating the score file digest and scorer record digest, produced 84 rejected deliveries. Each reported the changed role and wrote no receipt. For the temporal baseline, the delivery, both log-mass receipts and totals matched the four corresponding standalone results. The canonical delivery digest matched the standalone receipt bytes. All 342 Python fixtures passed. Julia 1.11.2 passed package setup and all 26 test sets. [Focused end-to-end fixture](../scripts/test_verify_pilot_independent_score_delivery.py)

## Reproduction and handoff

Use the [released staged panel](../data/README.md#pilot-release-receipt-index). Regenerate the [evaluation-exposure receipt](../notes/pilot/pilot-geographic-holdouts.md#recorded-exposure-on-common-evaluation-weeks), each target's exposure and the common evaluation observation exports. Create a distinct producer record for each side and emit its native keys, declared distributions and SciPy reference scores using the [receiving formats](../notes/pilot/pilot-geographic-holdouts.md#recompute-individual-weekly-log-masses). Give both Japanese prefectures NB2 means of 11.5 and 14.25 and shapes of 13 and 18, respectively for baseline and comparison. Use binomial probabilities of 0.032 and 0.046 in Region 1. Use beta-binomial probabilities of 0.044 and 0.060 and concentrations of 70 and 90 in Region 5. Pass the recorded PCR test denominator to the US distributions. Recompute scorer digests after pinning those files and run the combined command for each fold and screen.

```sh
python3 -B -m unittest discover -s scripts -p 'test_verify_pilot_independent_score_delivery.py'
```

These scores are a rehearsal at synthetic parameters. After the joint freeze, Torkel can attach both prediction producer records and both scorer records with their weekly distribution and score files. Will can verify the receipt. The producing review still needs evidence for the prediction-to-distribution mapping and the order of evaluation access. [Joint freeze packet](../notes/pilot/pilot-freeze-packet.md) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
