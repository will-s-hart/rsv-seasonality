# Pilot geographic holdout support and calibration

4 December 2026. Started from GitHub main `a2fa6cda5219b3599025b84e487aa7910e2c407f`.

The 1,460-row four-location bundle supports four single-location diagnostic folds. Each retains both countries and stages 622 or 623 training weeks, 156 tuning weeks and 103 or 104 held evaluation weeks. The two country-transfer directions have 414–416 retained training weeks and 206–208 held evaluation weeks. A separate exact interval calculation matched all weekly assignments and the eight exclusions. [Fold matrix and replay](../notes/pilot/pilot-geographic-holdouts.md)

The proposed blind variant uses external or training-location observation assumptions. A separate variant may use complete target weeks through 2016 to calibrate an observation scale while holding the climate response fixed. Will and Torkel can agree on these diagnostic folds and the training-only climate-support checks before any fit. The review used calendar and source support. Assessment of weather support and predictive scores awaits the continuous weighted panel. [Cutoff decision](https://github.com/will-s-hart/rsv-seasonality/issues/34)
