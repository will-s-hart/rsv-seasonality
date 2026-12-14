# Observation eligibility on the staged four-location panel

The staged weekly file matches the independent panel replay at SHA-256 `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e`. The audit retains all 1,460 native intervals and records membership in the provisional observation baseline and the established US PCR sensitivities. Its output includes published observation support and excludes numerical outcomes. [Panel staging](https://github.com/will-s-hart/rsv-seasonality/pull/60) · [Reporting screens](https://github.com/will-s-hart/rsv-seasonality/pull/91) · [Pilot release](https://github.com/will-s-hart/rsv-seasonality/issues/108)

| Location | Baseline training | Baseline tuning | Baseline evaluation | Unassigned crossing intervals |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | 207 | 52 | 104 | 2 |
| Okinawa | 207 | 52 | 104 | 2 |
| HHS Region 1 | 208 | 52 | 103 | 2 |
| HHS Region 5 | 208 | 52 | 103 | 2 |

The 25- and 100-test minima reduce Region 1 training to 191 and 172 weeks. The separate unflagged screen gives 206 training weeks in Region 1, 207 in Region 5 and 102 Region 5 evaluation weeks. The flag is retrospective and can depend on detections. Within a comparison, score common eligible keys and report support changes by split. The separate Japan release sensitivity uses paired notifications and site denominators from the same archive. [PCR audit](../notes/audits/weekly-reporting-qa-2013-2019.md#pcr-screen-support-in-the-two-us-pilot-regions) · [Paired-vintage PR](https://github.com/will-s-hart/rsv-seasonality/pull/103)

I rebuilt the panel from 29 surveillance pins and the four committed demographic inputs. The audit output reproduced byte for byte with SHA-256 `26437618f67e8612bf7c51afefb13618f081f5ca58148397f0f0cd03274699a1`. All 730 PCR keys and 4,380 screen flags matched the separate replay from the pinned CDC file. Fixtures covered a missing response, zero exposure and a mismatched staged digest, with numeric response perturbation leaving eligibility unchanged. Both Julia 1.10.14 and 1.11.2 loaded the project and the Python suite passed. [Replay command and data limits](../notes/audits/weekly-reporting-qa-2013-2019.md#eligibility-on-the-staged-four-location-panel)

Torkel owns the continuous resident-weighted weather. Will can join those bytes to the verified observation keys and finalize the observation evidence for each fold with Torkel. Blind transfer still requires supported target transmission, opening and observation inputs. The source and scoring freeze and empirical likelihood choice remain open. [Weather issue](https://github.com/will-s-hart/rsv-seasonality/issues/22) · [Transfer and cutoff decision](https://github.com/will-s-hart/rsv-seasonality/issues/34#issuecomment-7457106003)
