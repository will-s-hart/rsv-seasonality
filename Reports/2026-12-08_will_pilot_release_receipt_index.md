# Receipt index for the four-location pilot release

8 December 2026 · Starting main `13f8cf65063f1820f0a519e6193651a281911bcf` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The receiving command now has a receipt index option. It checks the staged observations, demography and measured weather, then regenerates the common evaluation exposure receipt from the same weekly panel. Both complete receipts must match the SHA-256 pins in the analysis manifest. The index records the common weekly digest, the two receipt digests and the status of the joint freeze. [Run instructions](../data/README.md#pilot-release-receipt-index) · [Manifest](../data/analysis-inputs.toml)

| Artifact | SHA-256 |
| --- | --- |
| Staged weekly panel | `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e` |
| Receiving receipt | `60e89dbd835529d18cd3d9e52e445cd5d65ea44908e461c2a3e1344740921d46` |
| Common evaluation exposure receipt | `0b89df2cd83048168ff9a35cd0b1cec9362940264aeee56fff5e2de0849e57a2` |
| Receipt index | `189ddbd881722896a9b0cdb0d6b5abe25336c2e7edd0ada485166b2af8827d99` |

The fresh panel build matched all 29 preserved surveillance source files and four committed demography source pins. It verified 1,460 native intervals, including eight crossing weeks, and 10,224 daily demography rows through the four terminal dates. All six measured weather artifacts and the exact native join passed. Replay of each existing command reproduced its published hash. Two index runs agreed byte for byte and all 18 panel and delivery input files retained their hashes. The exposure receipt covers 414 baseline evaluation intervals. Both volume floors retain all 414 intervals, and the flag sensitivity removes one Region 5 interval with 6,758 reported PCR tests. [Receiving scope](2026-12-08_will_pilot_bundle_receiving.md) · [Exposure scope](2026-12-08_will_pilot_evaluation_exposure.md)

All 215 Python fixtures passed, including rejection of a changed scoring receipt or a different weekly panel before index output. The Julia 1.11.2 setup check and Git whitespace check passed. Julia 1.10.14 and 1.11.2 each passed 22 test sets on the starting commit. The run used the preserved measured delivery and the pinned surveillance files. [Pilot source conventions](../data/README.md#receiving-check-for-the-four-location-pilot)

Will can attach the index to the release evidence and keep the full exposure receipt within scoring. The index records the pending freeze and `analysis_ready = false`. Torkel can add the selected lag, screened fit keys, daily propagation and donor rules. Will and Torkel can then record the joint observation, opening, transfer and scoring choices before evaluation. [Weather and likelihood issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
