# Population extrapolation for HHS Regions 1 and 5

The daily adapter interpolates resident populations between July 1 anchors from 2013 through 2019. For earlier days, flat extrapolation holds the 2013 value and linear extrapolation extends the 2013–2014 segment. The pinned Census file also contains July 1 estimates for 2010–2012. This audit compares each projection with those earlier estimates from the same intercensal release. It uses all ages and the six states in each region. The two state sets match the adapter's `hhs1` and `hhs5` presets. [Renewal conventions](../modelling-methodology.md#daily-renewal-implementation) · [Census table documentation](https://www.census.gov/data/datasets/time-series/demo/popest/intercensal-2010-2020-state-detail.html) · [HHS Region 1](https://www.hhs.gov/about/agencies/iea/regional-offices/region-1/index.html) · [HHS Region 5](https://www.hhs.gov/about/agencies/iea/regional-offices/region-5/index.html).

| Region | July 1 | Census estimate | Flat difference | Linear difference |
| --- | ---: | ---: | ---: | ---: |
| 1 | 2010 | 14,476,418 | +1.774% | +0.006% |
| 1 | 2011 | 14,565,199 | +1.154% | −0.018% |
| 1 | 2012 | 14,651,922 | +0.555% | −0.027% |
| 5 | 2010 | 51,763,123 | +1.017% | +0.053% |
| 5 | 2011 | 51,933,953 | +0.685% | +0.044% |
| 5 | 2012 | 52,091,587 | +0.380% | +0.061% |

Differences are relative to the Census estimate on the stated date. Linear extrapolation was closer on all six dates. Census estimated those dates within the same intercensal series as 2013–2014. This is a check against earlier estimates from that series. Its direct comparison starts in 2010.

The illustrative burn-in starts on 1 December 2008. At that date, linear extrapolation lowers starting population by 2.652% in Region 1 and 1.457% in Region 5 relative to flat. The differences shrink to −0.290% and −0.159% at the first US reporting interval on 30 December 2012. At the illustrative terminal start on 30 December 2019, the relative differences are +0.119% and +0.083%. Between the first and last July anchors both modes give the same population. The retrospective pilot stages the first native US week from 30 December 2012. The seven preceding days are weather lag inputs. The 2008 opening and 30 December 2019 are illustrative calibration dates for this population-only comparison. [US reporting intervals](weekly-observations-2013-2019.md) · [Input contract](../../data/demographic-sources.toml).

The committed daily demographic replay already exercises both extrapolation options with monthly state/DC births. The optional 2012 anchors are a separate source-backed sensitivity. Will can evaluate the epidemiological opening state once the continuous resident-weighted weather is available. Estimated resident counts describe the stated geographic footprints. Surveillance catchment requires separate provider evidence. [Daily demographic replay](daily-demography-committed-pilot.md) · [Pilot calendar and source convention](../modelling-methodology.md#first-pilot-inputs)

## Reproduce the population comparison

Stage the original `SC-EST2020INT-ALLDATA6` Census CSV or a byte-identical copy. The source contract checks its SHA-256 during staging and replay. This read-only check prints both extrapolation results and leaves the published estimate field empty on dates without a matched July 1 anchor. [Population staging](demographic-sources-2013-2019.md#reproduce-locally).

```sh
python3 -B scripts/demographic_sources.py stage us-states --from-file /path/to/sc-est2020int-alldata6.csv
python3 -B scripts/check_population.py check-us-extrapolation
```
