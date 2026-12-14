# Negative PCR test volumes after the training period

2 December 2026 · Run starting commit `1c12d8c57f96e5c9898887b272c49446321777e8` · PR base `5ec58735f74282a0706fa8d6b2eb517f2bc2f38c`

I fitted region-specific annual waves for reported negative PCR tests using 2013–2016 in HHS Regions 1, 2 and 5. Observed totals in 2017–2019 were 1.38–2.99 times the predicted totals. Adding a log-linear training trend overshot the later totals, with observed-to-predicted ratios of 0.24–0.94. Both patterns held when using complete observation intervals and dropping native flags. [Design and results](../notes/audits/nrevss-background-testing-2013-2019.md).

The original CDC file matched the project SHA-256 pin. A separate fit from the raw CSV using normal equations reproduced each statistic in all 54 summary rows. These results measure aggregate background prediction and leave the causes of changing volumes unresolved. Will can use them to design observation sensitivities while seeking stable-contributor testing evidence. [Analysis plan](../notes/archive/analysis-plan-2026-12-14.md#annual-nrevss-reported-pcr-positivity).
