# Surveillance cutoff replay

2 December 2026 · Starting commit `1c12d8c57f96e5c9898887b272c49446321777e8`

The SHA-256-verified CDC export has 7,300 region–week–assay grid rows. Complete-interval assignment leaves 40 unassigned, covering the first source week of 2013 and the first source week of 2018. Every affected row is present, tested and unflagged. Pooled reported PCR positivity across all ten regions decreases by 0.064 percentage points in training and 0.071 in holdout. Tuning is unchanged. A second calculation from the raw CDC date and week fields matched the affected keys. [Replay and results](../notes/audits/weekly-observations-2013-2019.md#historical-nrevss-cutoff-replay)

The Japan calendar identifies 2013 W01 and 2016 W52 as the affected diagnosis weeks. The pinned Japan workbooks were missing in this environment, and the archive request returned a proxy HTTP 403. Will can quantify the affected Japan reports and sentinel-site weeks when the verified inputs are available. Will and Torkel still need to agree the retrospective cutoff policy. [Analysis plan](../notes/archive/analysis-plan-2026-12-14.md#decision-gates-and-immediate-actions)
