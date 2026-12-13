# Verify paired scores from independent predictions

13 December 2026 · [Starting main `02824001a40e86f56124708226133dcc6c815c60`](https://github.com/will-s-hart/rsv-seasonality/commit/02824001a40e86f56124708226133dcc6c815c60) · [Prerequisite #336](https://github.com/will-s-hart/rsv-seasonality/pull/336) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The retrospective evaluation protocol calls for paired scores from a calendar reference and a climate fit on the same native weeks. The receiving command accepts one prediction and one independently pinned producer record per side. It checks both against the released fold and target exposure, validates the two scorer key files against the common evaluation receipt, and binds each scorer to its own prediction and producer digest. Two fits that emit identical bytes can still have different producer digests. The existing single-prediction command remains available for fixed-mean comparisons. [Receiving command and record fields](../notes/pilot-geographic-holdouts.md#verify-scores-from-two-prediction-producers)

## Synthetic rehearsal on the released calendar

All seven outcome-free exposure exports matched their published pins. I built synthetic prediction CSVs with constant means of 2.5 and 3.25 on the target exposure dates and wrote each scorer's native keys in opposite order. A separate enumeration of complete holdout intervals in the staged panel matched all 7,443 fold-by-screen intervals and every common exposure total across the 42 cases. The comparison treated Japan's baseline as its screen support and applied the specified US test floors and original flags on the same rows. Each calendar receipt matched the separate native-key verifier. [Common evaluation rule](../notes/pilot-geographic-holdouts.md#verify-the-keys-summed-in-a-paired-evaluation)

The verifier rejected all 168 substitutions that repinned a scorer record to the other side's prediction or producer digest. A fixture also accepts identical prediction bytes with their own producer records and rejects the wrong producer when those bytes coincide. The shared scorer check from #336 reproduced all 42 fixed-prediction score receipt outputs from the starting implementation byte for byte.

| All-location fold with unflagged screen | Verified value |
| --- | --- |
| Common native evaluation intervals | 413 |
| Calendar receipt SHA-256 | `9d08a52a8f958c3c1d901ca1cf69519e78328b3bb572864c67cee2866eec5d62` |
| Two-producer receipt SHA-256, reproduced twice | `51c2ddf0268bb09a4076aee6cd9c4eaa208917883894d6de504b4f525b31b37e` |

To repeat the rehearsal, build the [pinned panel and evaluation receipt](../data/README.md#pilot-release-receipt-index) and generate the [target exposure files](../notes/pilot-geographic-holdouts.md#recorded-exposure-for-target-predictions) with `--verify-release`. Write synthetic prediction CSVs with `location_id,week_start,mean`, sorted by location and native week start. Use `a` and `b` repeated 40 times as the baseline and comparison commit placeholders in the respective producer and scorer fixtures. Record each prediction, producer record and scorer input digest using the field names in the receiving instructions. Produce both native key files for each released comparison and supply the four record digests to the command. To test either provenance mismatch, replace exactly one of `prediction_sha256` and `prediction_run_sha256` with the other side's digest and calculate a fresh pin for the changed scorer record.

On the combined branch, all 304 Python fixtures and 25 Julia 1.11.2 test sets passed, along with Julia setup and the Git whitespace check.

The replay used synthetic predictions and released calendar and denominator information. The command establishes the delivered artifact links. After Will and Torkel agree the scoring settings, Torkel can supply the original calendar-reference and comparison predictions, their producer records, both scorer records and the four independent digests. Will can verify the handoff and reconcile the actual numerical scores. [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
