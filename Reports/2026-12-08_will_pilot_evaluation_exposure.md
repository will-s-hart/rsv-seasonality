# Recorded exposure on the pilot’s common evaluation weeks

8 December 2026 · 01:00 UTC scheduled run · Starting main `7bf5d7d584b2377733e3d78c023043813d1b1490`

The seven-fold scoring receipt now sums recorded denominators on exactly the same native weeks used for each baseline-to-screen comparison. Both PCR volume thresholds preserve all 414 eligible weeks. The flag sensitivities exclude the HHS Region 5 interval from 30 December 2018 through 5 January 2019 and its 6,758 reported PCR tests. That is 1.67% of Region 5's baseline test total. The exclusion appears in the temporal baseline, Region 5 holdout and US holdout. [Run instructions](../notes/pilot/pilot-geographic-holdouts.md#recorded-exposure-on-common-evaluation-weeks) · [Pilot release](https://github.com/will-s-hart/rsv-seasonality/issues/108)

| Scoring location | Recorded denominator | Baseline weeks | Baseline denominator | Common weeks under flag screens | Common denominator under flag screens |
| --- | --- | ---: | ---: | ---: | ---: |
| Hokkaido | Paediatric sentinel site-weeks | 104 | 14,450 | 104 | 14,450 |
| Okinawa | Paediatric sentinel site-weeks | 104 | 3,532 | 104 | 3,532 |
| HHS Region 1 | Reported PCR tests | 103 | 82,779 | 103 | 82,779 |
| HHS Region 5 | Reported PCR tests | 103 | 405,646 | 102 | 398,888 |

The panel rebuild verified all 29 surveillance pins and four committed demography pins. The source replay read the final 2018–2019 JIHS paediatric Table 14-1 sites and the historical CDC week dates, PCR test totals and flags. It matched the 414 staged native intervals and denominators and found all 2,898 corresponding location-days in the measured regional file. A separate SQLite calculation reproduced all 35 common key sets and 60 location-by-screen exposure summaries. The clock and regional join replay reproduced the published receipt byte for byte. All 191 Python fixtures, Julia 1.11.2 setup and 22 Julia test sets passed on the branch integrated with `601a7da583803d4cd6318d30c8e340f12a2897d4`. [Previous screen receipt](2026-12-07_will_pilot_fold_screen_support.md) · [Measured delivery](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7496047159)

| Verified artifact | SHA-256 |
| --- | --- |
| Staged weekly panel | `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e` |
| Native regional and clock join receipt | `4e8302d5a32eab2c5353b14ffa0b8d3c4a4d7956016ea97bdf2c4529439aad8b` |
| Fold receipt from the default command | `2cf63afd9d485abab9e8b3c16bc5dd99d0b491298338cf5e3b5e6956cf3ed626` |
| Fold receipt including evaluation exposure | `0b89df2cd83048168ff9a35cd0b1cec9362940264aeee56fff5e2de0849e57a2` |

The flag and outcome-availability masks belong on the scoring side. Use the recorded target denominators for blind predictions and report matched weeks and exposure alongside each score once Will and Torkel agree the reporting and scoring protocol. [Blind exposure export](../notes/pilot/pilot-geographic-holdouts.md#recorded-exposure-for-target-predictions) · [Pilot release](https://github.com/will-s-hart/rsv-seasonality/issues/108)
