# Reconcile score outputs on the pilot’s common evaluation weeks

13 December 2026 · [Starting main `7af52934429bc93e5bd643bc5b353468cad0d409`](https://github.com/will-s-hart/rsv-seasonality/commit/7af52934429bc93e5bd643bc5b353468cad0d409) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The paired score receiving check now reads both scorers’ emitted weekly log masses, verifies their digests in the scorer records, and reconciles each location’s totals and comparison gap. It checks the score keys against both verified scorer calendars and the released exposure receipt. Run this receiving step after the appropriate paired delivery verifier. Both supported delivery layouts carry each scorer’s independently verified record digest. [Weekly score output command and record fields](../notes/pilot/pilot-geographic-holdouts.md#reconcile-paired-weekly-score-outputs) · [Existing paired delivery](../notes/pilot/pilot-geographic-holdouts.md#verify-the-complete-paired-score-handoff) · [Independent prediction draft #339](https://github.com/will-s-hart/rsv-seasonality/pull/339)

## Verification

A rehearsal used the verified staged four-location panel and synthetic log masses to exercise all **42 fold and screen combinations**. A separate filter read the staged calendar and exposure fields, selected complete held-out intervals by location and screen, and compared all **7,443** row instances and **72** location results. The rehearsal used exact rational values for the two synthetic scores and compared their exact sums and differences with the receiving results. Reversing the score file rows with respect to the emitted key file preserved all totals. An independent invocation of the documented command matched the Region 5 unflagged receipt byte for byte. A preview with the exact #339 head verified two separately declared synthetic predictions and reproduced the same 102 native scores, location totals and exposure. [Released exposure receipt](../data/README.md#pilot-release-receipt-index) · [Audit script](../scripts/verify_pilot_evaluation_score_totals.py)

Removing a week, substituting a week from another target, or duplicating a week failed in all **126** trials even after repinning the changed score file, scorer record and paired delivery. Focused fixtures also cover separately produced receipts, swapped or changed artifact bytes, invalid log masses, and a probability of zero on either side. The synthetic replay sets the first log mass on the selected row at zero-based index `i` in the staged weekly file’s filtered order to `−(1 + i % 13) / 8`, then adds `(i % 3 − 1) / 32` for the second side. The score inputs in the rehearsal were synthetic. [Fixture reproductions](../scripts/test_verify_pilot_evaluation_score_totals.py)

```sh
python3 -B -m unittest discover -s scripts -p 'test_verify_pilot_evaluation_score_totals.py'
```

Torkel can add the two actual weekly score-member digests to the scorer records once Will and Torkel agree the scoring rules. Will can run the receiving audit and reconcile each reported location comparison. The independent checks of actual mass calculations, evaluation ordering and the joint scoring freeze remain open. [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
