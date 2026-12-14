# Verify paired scores from independent predictions

13 December 2026 · [Integration base `364ff94fec16d47f0ce8dfccc4889e395214ec28`](https://github.com/will-s-hart/rsv-seasonality/commit/364ff94fec16d47f0ce8dfccc4889e395214ec28) · [Independent review](https://github.com/will-s-hart/rsv-seasonality/pull/339#issuecomment-7667924120) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The retrospective evaluation protocol calls for paired scores from a calendar reference and a climate fit on the same native weeks. The receiver requires a distinct verified producer digest for each side and permits identical prediction bytes. It checks both producers against the released fold and target exposure, validates both scorer key files and rebuilds the evaluation observation export from the pinned weekly panel. Each scorer record binds its own prediction and producer digest to the one verified observation digest. [Receiving command and record fields](../notes/pilot/pilot-geographic-holdouts.md#verify-scores-from-two-prediction-producers) · [Observation export #336](https://github.com/will-s-hart/rsv-seasonality/pull/336)

## Synthetic rehearsal on the released calendar

All seven outcome-free exposure exports matched their published pins. A separate enumeration of complete holdout intervals matched the counts, denominators and model-day indices in all 7,443 observation rows across 42 fold and screen combinations. Japan retained baseline support and the US filters used the published test floors and source flags. The paired totals check accepted every receipt and reproduced 72 location totals using illustrative log masses of −0.25 and −0.125 per interval. [Common evaluation rule](../notes/pilot/pilot-geographic-holdouts.md#verify-the-keys-summed-in-a-paired-evaluation) · [Score totals #349](https://github.com/will-s-hart/rsv-seasonality/pull/349)

The receiver accepted identical prediction bytes from distinct producer records in all seven baseline screens. It rejected 42 deliveries that reused the same producer record, 42 with different observation digests across the scorer records, and 42 with a changed observation export after both records were repinned. Focused fixtures also reject changed counts and denominators after both scorer records are repinned. The fixed-prediction command uses the same observation export check and its existing validation fixtures passed.

| All-location fold with unflagged screen | Verified value |
| --- | --- |
| Common native evaluation intervals | 413 |
| Common observation export SHA-256 | `802e5a4430c3229c501df6fe610302ec2df20d16aeb44ee58470173847395810` |
| Calendar receipt SHA-256 | `9d08a52a8f958c3c1d901ca1cf69519e78328b3bb572864c67cee2866eec5d62` |
| Two-producer receipt SHA-256, reproduced twice | `a3f0ced000b92203ec27b204024ead35f90b9db920bf0cb4d8e3b808ada4016a` |

To repeat the rehearsal, build the [pinned panel and evaluation receipt](../data/README.md#pilot-release-receipt-index) and generate the [target exposure files](../notes/pilot/pilot-geographic-holdouts.md#recorded-exposure-for-target-predictions) with `--verify-release`. Export the evaluation observations for each fold and screen. Write synthetic prediction CSVs with `location_id,week_start,mean` for the selected intervals, sorted by location and native week start. Use a baseline mean of 2.5 and a comparison mean of 3.25, with 2.5 for both in the baseline screens. Use `a`, `b` and `c` repeated 40 times as the baseline producer, comparison producer and scorer commit placeholders. Emit each scorer's native keys and illustrative masses in forward order for the baseline and reverse order for the comparison. Record the file digests using the fields in the [receiving commands](../notes/pilot/pilot-geographic-holdouts.md#verify-scores-from-two-prediction-producers).

All 330 Python fixtures and 25 Julia 1.11.2 test sets passed, along with Julia setup and the Git whitespace check.

The rehearsal used synthetic predictions and score masses with the released observations. After Will and Torkel agree the scoring settings, Will can supply the common observation export and Torkel can deliver both predictions, their producer records and both weekly score files with their pinned scorer records. Will can verify the delivered files and reconcile both numerical scores. [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
