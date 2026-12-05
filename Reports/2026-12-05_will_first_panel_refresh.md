# First panel refreshed after the ERA5 decision

5 December 2026 · First-panel head `afaa65220be412582f734d050fa20b753818af65` · Main parent `2898369fc417e960492edd96ebab1b1d28b9ead0`.

The new ERA5 guidance in #78 and the first-panel progress in #60 edited adjacent paragraphs in the analysis plan. The integration preserves Torkel's new weather and census action and Will's staged surveillance and demography action. The panel implementation and data staging rules are the same as the earlier reviewed head. [ERA5 decision](https://github.com/will-s-hart/rsv-seasonality/pull/78) · [Original first-panel review](https://github.com/will-s-hart/rsv-seasonality/pull/60#pullrequestreview-6204497345)

A fresh rebuild verified 29 surveillance pins and four committed demographic input hashes. The 1,460-week CSV, four daily CSVs totaling 10,224 rows and the bundle manifest matched the earlier verified files byte for byte. The four demographic sidecars match in all fields except the new generation timestamps. Julia 1.11.2 setup, all 18 Julia test sets and 136 Python fixtures passed. The refreshed commit is eligible for the regular PR checks. Independent review and merge remain open in [PR #60](https://github.com/will-s-hart/rsv-seasonality/pull/60).
