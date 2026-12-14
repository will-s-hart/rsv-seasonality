# Verify the released observations used by both pilot scorers

13 December 2026 · [Starting main `02824001a40e86f56124708226133dcc6c815c60`](https://github.com/will-s-hart/rsv-seasonality/commit/02824001a40e86f56124708226133dcc6c815c60) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

Both scorers can report the correct native intervals while consuming different counts or denominators. The new export selects the observed rows on the released common calendar and retains the native model-day indices. The paired delivery verifier can reconstruct those bytes and require both independently pinned scorer records to name the exact observation file. The existing prediction and calendar receipts still cover their own artifacts. [Export and scorer fields](../notes/pilot/pilot-geographic-holdouts.md#bind-both-scorer-records-to-the-released-observations)

## Rehearsal

The weekly input matched `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e` and the common evaluation exposure receipt matched `0b89df2cd83048168ff9a35cd0b1cec9362940264aeee56fff5e2de0849e57a2`. A separate CSV filter selected complete evaluation rows by held geography, observation availability, PCR test floor and source flag. It matched all 7,443 row instances across seven folds and six screens. The Region 5 unflagged export has 102 intervals and SHA-256 `8b9e8d86b007fbeed7cf33d2e5823ec80ccd3601567b4c9e1d0ad5ca0df80b0e`.

The receiving check accepted all 42 rehearsals with synthetic prediction and scorer records and the pinned historical observations. It rejected all 126 altered deliveries after both scorer records were repinned to name the altered file. Within each rehearsal, the negative cases changed one count, changed one denominator, or omitted one row. The existing invocation without the two observation arguments reproduced its prior receipt byte for byte. All 298 Python fixtures passed. Julia 1.11.2 setup and Git whitespace checks passed.

Run the [documented export and delivery commands](../notes/pilot/pilot-geographic-holdouts.md#bind-both-scorer-records-to-the-released-observations) in the scoring workspace. The rehearsal verifies input identity and includes no model fit or held-out score. Will can supply the released observation file once Will and Torkel freeze the fold, screen and scoring settings. Torkel can include the observation digest in each independently published scorer record. Will can verify both records and then reconcile the numerical scores. [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
