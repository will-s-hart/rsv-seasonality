# Daily Japan population and births for the pilot

2 December 2026 · Run starting commit `1c12d8c57f96e5c9898887b272c49446321777e8` · Branch parent `02ec1219ec166511154ca1d0bf672f0cfcbf71e3`

The runner recovered the 25 pinned Japan demographic inputs, validated 329 annual population rows and 3,948 monthly birth totals, and ran the daily adapter in both modes for Hokkaido and Okinawa. Linear versus flat extrapolation changes the initial population at the illustrative 2008 burn-in start by +2.76% and −2.05% respectively. The two modes agree on the birth rates. [Daily check and reproduction](../notes/daily-demography-japan-pilot.md).

Independent rational arithmetic checked the four 4,047-row series, including terminal day starts, and all four input and output checksum records. This measures the effect on model inputs. Will can repeat the comparison on the audited US population and natality panels on department. [Analysis plan](../notes/analysis-plan.md#decision-gates-and-immediate-actions).
