# Verify one fixed prediction across paired pilot scores

10 December 2026 · Starting main `5743bf316bf059cd4c6d15468e8bd1ce9595aad1` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

Two score records can use the same native weeks and still refer to different predictions. The receiving command checks both records against the prediction hash recorded before scoring and the receipt from the paired calendar check. It compares each scorer's key-file digest with the corresponding digest in that receipt, so the files can differ in row order. It also checks the fold, common screen, weekly panel and exposure receipt pins, and returns the scorer commit and verified record digest for each side. [Command and TOML fields](../notes/pilot/pilot-geographic-holdouts.md#verify-a-fixed-prediction-across-paired-scores)

## Validation

The replay reused the measured evaluation exposure receipt with SHA-256 `0b89df2cd83048168ff9a35cd0b1cec9362940264aeee56fff5e2de0849e57a2`. Example key files from all seven folds and six screens used the pinned common intervals, with the comparison rows in reverse order. The exact calendar verifier at `8bc632cbaf01044bfdb14851ae786f934375029b` emitted all 42 calendar receipts. Each resulting pair of synthetic scorer records pointed to a single prediction CSV with a constant illustrative mean of 2.5. The new command verified every pair. This repeated the calendar and prediction handoff with examples on the measured dates. [Prior independent calendar and exposure replay](https://github.com/will-s-hart/rsv-seasonality/blob/8bc632cbaf01044bfdb14851ae786f934375029b/Reports/2026-12-09_will_paired_evaluation_keys.md)

| All-location retrospective flag example | Verified value |
| --- | --- |
| Common intervals | 413 |
| Paired calendar SHA-256 | `9d08a52a8f958c3c1d901ca1cf69519e78328b3bb572864c67cee2866eec5d62` |
| Fixed prediction SHA-256 | `8fbd163bb99a455971f652da63166539288132ce0f32fd426265d18b346c0908` |
| Output receipt SHA-256 on two runs | `fe78bb1233ac1f5bebfdbba36f2169a73e041b3daac04805cb17ee73efd121b3` |

A separately pinned replacement comparison record retained the same calendar and key-file digests and pointed to a prediction CSV on the identical intervals with an illustrative mean of 2.75. The command rejected its prediction digest and returned empty stdout. Five fixtures also check the fold, screen, role and key-file bindings, the exposure pin, and changed bytes in each of the four pinned inputs. All 228 Python fixtures passed. Julia 1.11.2 setup and all 23 root test sets passed with a writable depot.

The example verified the claimed artifact identities. It used synthetic predictions and run records, and read no held outcome values. The scope is a comparison that intentionally shares a prediction file across scores.

## Scoring handoff

Once the scoring protocol is agreed, Torkel can record the prediction file and digest before evaluation. Both scoring runs can then supply their pinned TOML records and the native key files they actually sum. Will can verify both calendars and the prediction binding and retain the two receipts with the scoring evidence. Will and Torkel own the joint decision on observation, opening, transfer and scoring rules. [Scoring handoff](https://github.com/will-s-hart/rsv-seasonality/issues/108#issuecomment-7566039549)
