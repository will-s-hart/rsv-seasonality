# Verify the weekly inputs to a pilot prediction

11 December 2026 · [Starting main `a29aefd39d52a9c265b29d4e2c62985791ca7fe6`](https://github.com/will-s-hart/rsv-seasonality/commit/a29aefd39d52a9c265b29d4e2c62985791ca7fe6) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The new verifier checks a fold’s retained training CSV, retained tuning CSV and target exposure CSV before handing the files to a prediction run. It rebuilds each fitting export using its specified screen and the committed weekly release digest, then checks the target exposure against the fold’s committed export digest. The receipt carries the release and file hashes, fold and screen settings. It can travel with the files while the staged panel and target calibration and evaluation outcomes stay in their designated workspaces. [Verifier](../scripts/verify_pilot_predictor_inputs.py) · [Run instructions](../notes/pilot/pilot-geographic-holdouts.md#verify-the-weekly-predictor-inputs-against-the-release)

## Validation on the pinned panel

The staged weekly SHA-256 matched `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e`. The command accepted 42 same-screen receipts across seven folds and six screens. An independent calculation applied the complete native date intervals, geography and observation eligibility rules and matched all fields of 30,565 rows across 84 fitting exports. Projecting the released exposure fields independently matched 4,380 rows across the seven target exposure files. [Release pins](../data/analysis-inputs.toml)

The mixed-screen Region 5 example in the run instructions verified 586 training rows, 156 tuning rows and 365 target exposure rows. Its receipt reproduced byte for byte with SHA-256 `4a4106d268499d8992d1189d84a0e7c7a9501fe8cae836bf26c6733a6560f01d`. These screens exercise the command’s role-specific settings. Will and Torkel still own the protocol choice.

| File | Screen | SHA-256 |
| --- | --- | --- |
| Retained training | 100-test minimum | `172eb13c93c7084d44a216800cdf36ee2f7764fb0540ed4e2136d8dd3ea1b50a` |
| Retained tuning | Baseline | `04701cc0e0bd4a8c01f1e70b7f4c5dc6f8cf3a91af953ac33ebde08f05ccbe4c` |
| Region 5 target exposure | All native weeks | `08eac0afc46a7488da34230c885a66f366c22108302cd456d986c375b45c0177` |

Five synthetic fixtures verify screen selection and rejection of a changed tuning value, a role swap, held evaluation and target calibration rows, another fold’s exposure, an added outcome field, and a reissued staging manifest. A changed tuning file caused CLI exit 1 with empty standard output. All 270 Python fixtures, Julia 1.11.2 setup and Git whitespace checks passed. [Regression fixtures](../scripts/test_verify_pilot_predictor_inputs.py)

Will can issue the three verified weekly files and the receipt for the first selected fold. Torkel can record the consumed file hashes in the producing run once both owners agree the prediction and scoring protocol. The producing record and later scoring receipts complete the handoff. [Prediction record and scoring receipts](../notes/pilot/pilot-geographic-holdouts.md#verify-the-prediction-exposure-receipt)
