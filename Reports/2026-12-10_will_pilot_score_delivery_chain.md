# Verify a single fold across prediction and paired scoring

10 December 2026 · Starting GitHub main `e3731c9fd19e6f7ad02e22d2301b005c9c1284bf` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

A pre-scoring prediction digest can be copied from a different fold. A paired score check can then succeed when both scorer records name that digest and have the requested fold's correct native weeks. The receiving command verifies the producer's declared fold and the released prediction exposure before it uses the prediction digest for either scorer. It rebuilds the paired calendar from both emitted key files and keeps all three receipts together. [Command and record fields](../notes/pilot/pilot-geographic-holdouts.md#verify-the-complete-paired-score-handoff)

## Replay

The fresh panel reproduces all seven published exposure CSVs and evaluation-exposure receipt `0b89df2cd83048168ff9a35cd0b1cec9362940264aeee56fff5e2de0849e57a2`. I generated a synthetic prediction with mean 2.5 on the released native intervals for each fold. The replay passed all 42 fold and screen combinations, using opposite row orders for the two scorer key files. The combined command reproduced each standalone calendar receipt's digest.

For each combination, I substituted each of the six other folds' prediction files and valid producer records. Both synthetic scorer records were repinned to claim the substituted prediction while retaining the requested fold's exact key files and metadata. All 252 substitutions failed before the command wrote a receipt. The standalone paired-score verifier accepted the 42 tested substitutions made via its raw prediction digest option. That option continues to check the digest it receives. All 251 Python fixtures, Julia 1.11.2 setup and Git whitespace checks passed.

| Temporal fold, unflagged screen | Verified value |
| --- | --- |
| Common native evaluation intervals | 413 |
| Calendar receipt SHA-256 | `9d08a52a8f958c3c1d901ca1cf69519e78328b3bb572864c67cee2866eec5d62` |
| Combined receipt SHA-256, reproduced twice | `1879ac82ea7644dc4903384d4c117ad7e5f0d176a9acd63cccac75fca3ed42de` |

This replay uses released native dates and exposure and synthetic prediction and run-record content. It verifies linkage between the delivered artifacts. Establishing when the prediction was fixed and whether the reported scores were computed correctly requires the producing runs and numerical checks. Once the protocol is agreed, Torkel can supply the two key files, the prediction and the three original records with their published digests. Will can verify the paired handoff before numerical score reconciliation. [Joint freeze](https://github.com/will-s-hart/rsv-seasonality/issues/108)
