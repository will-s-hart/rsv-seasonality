# Which PCR flags depend on the training reference dates?

8 December 2026 · Starting main `207021120a513a2019064bcb1b27578ec3086f79` · [Retrospective reporting issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

Limiting the seasonal flag calculation to weeks ending by the 31 December 2016 training cutoff adds one flag among the 416 complete PCR training weeks in HHS Regions 1 and 5. Region 1’s last training week breaches the detection threshold when its surveillance season uses only the 26 weeks ending by the cutoff. The supplied flag for that week is zero. The calculation uses the two-sided three-sample-standard-deviation rule verified for the five complete CDC seasons. [Historical flag reconstruction](../notes/audits/surveillance-audit-2013-2019.md#historical-outlier-flag-reconstruction)

Restricting the reference to complete training intervals also removes both January 2013 flags. Those early weeks are compared with 25 complete training weeks under the narrower rule and 52 weeks under the full 2012–2013 surveillance-season reference. The table lists all differing native keys. [Complete local intervals](../notes/modelling-methodology.md#retrospective-surveillance-cutoffs)

| Region | Native week end | Supplied flag | Seasons clipped at the training end | Complete training weeks only |
| --- | --- | ---: | ---: | ---: |
| 1 | 2013-01-19 | 1 | 1 | 0 |
| 5 | 2013-01-12 | 1 | 1 | 0 |
| 1 | 2016-12-31 | 0 | 1 | 1 |
| **Total flagged among 416 weeks** | | **3** | **4** | **2** |

```sh
python3 -B scripts/check_nrevss_historical_outliers.py "$NREVSS_CSV" \
    --pilot-training-reference > results/nrevss-pilot-training-flag-reference.csv
```

The command verifies the existing CDC source pin `157893051636c43a29b7a881e6d031dc2381ce157c553b33c3586f992e7348cc`. The new output records each complete native training key and the test and detection indicators for both truncated references. An independent date join matched all 416 keys and source flags to the staged input. Recalculating with Python’s sample standard deviation matched both references on every row. The training reference receipt hashes to `53971dda9dc6db35a68a8dc22f2b585387e36298a225a09432d001a17a048f4d`. The original full-season output retained SHA-256 `cc320d684243b1aef7e26d0ba7e7a6f950835cdcd5931e8f55ae77c6cf8dc84d`.

All 215 Python fixtures, Julia 1.11.2 setup and the Git whitespace check passed. The focused cutoff fixture checks both reference sizes, the first complete training week and the detection-only breach at the terminal date.

The replay fixes only the calendar used to calculate the indicator. Will can keep all tested weeks in the retrospective baseline and use the supplied flags for the separately labeled comparison on common weeks. An as-of analysis still needs the historical release dates, revisions and the provider’s contemporaneous calculation rule. [Screen support](../notes/audits/weekly-reporting-qa-2013-2019.md#pcr-screen-support-in-the-two-us-pilot-regions) · [Pilot freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
