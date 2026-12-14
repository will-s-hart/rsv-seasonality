# Recompute weekly pilot predictive log masses

13 December 2026 · [Starting main `364ff94fec16d47f0ce8dfccc4889e395214ec28`](https://github.com/will-s-hart/rsv-seasonality/commit/364ff94fec16d47f0ce8dfccc4889e395214ec28) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The receiving check now recomputes each declared Japan NB2 and US PCR binomial or beta-binomial log mass on the released native evaluation keys. The independently pinned scorer record links the observed rows, emitted distributions and emitted log scores. The audit rebuilds the observation table from the release pins and compares the emitted values with full log probabilities, including combinatorial terms. The calculation uses the profile checks' tolerances of `1e-7` absolute or `1e-12` relative. It keeps impossible observations as `-Inf`. [Input format and command](../notes/pilot/pilot-geographic-holdouts.md#recompute-individual-weekly-log-masses) · [Paired score sums #349](https://github.com/will-s-hart/rsv-seasonality/pull/349)

Julia 1.11.2 generated 414 reference log masses on an entirely synthetic four-location panel. An independent native-date and screening filter drove the Python replay across all 42 fold and screen combinations. The check matched 6,624 row instances and 72 location results, including 60 instances of impossible observations. The largest finite difference was `2.28e-13` log units when rounded upward. It rejected all 42 deliveries after one finite score was reduced by one log unit and both the score file and record were repinned. Julia setup and all 327 Python fixtures passed.

The focused fixtures compute representative masses by exact rational formulas. They also verify family-specific parameter columns, missing and duplicate score-input rows, altered observations and point masses. The NB2 check uses successive mass ratios and recovers the Poisson limit at large finite shape. The PCR check uses the existing independent probability-mass calculation. [Focused fixtures](../scripts/test_verify_pilot_evaluation_log_masses.py)

```sh
python3 -B -m unittest discover -s scripts -p 'test_verify_pilot_evaluation_log_masses.py'
```

Torkel can emit the final expected reports or PCR probabilities and their dispersion parameters, then record the file's `evaluation_score_inputs_sha256` alongside the weekly score digest after the joint scoring freeze. Will can recompute each side's reported masses and link both numerical receipts to the paired totals. The producing records and code still need to establish the prediction-to-distribution transformation and the order in which the scorer used held outcomes. The replay used synthetic observations and distributions. [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
