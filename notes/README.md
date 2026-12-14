# Notes

## Core documents

| Document | Use it for |
| --- | --- |
| [Analysis plan](analysis-plan.md) | Current milestones, owners, parked work and decisions waiting on people |
| [Decisions](decisions.md) | Settled choices, reset rules and pre-freeze defaults |
| [Modelling methodology](modelling-methodology.md) | Scientific design: hypothesis, renewal model, observation links, comparators, transfer protocol |
| [Data sources](data-sources.md) | Acquisition routes and the staging of the pilot weather |
| [Literature review](literature-review.md) | Evidence on climate, behaviour and RSV seasonality |
| [UDE types considered](ude-types-considered.md), [introduction to UDEs](introduction-to-udes.pdf) | Background on universal differential equations |
| [Scheduled runs](scheduled-runs.md) | Agent roles and skills |

## Records

These are dated reference records. The work in them is finished or parked. Cite them as evidence. Don't extend them unless a current milestone needs it, as [R1](decisions.md#reset-14-december-2026) requires.

### Pilot design: [`pilot/`](pilot/)

- [Freeze packet](pilot/pilot-freeze-packet.md): input pins, fold support and the open freeze decisions. M4 replaces it with a one-page freeze record.
- [Geographic hold-outs](pilot/pilot-geographic-holdouts.md): fold definitions, observation files for fitting and tuning, and the screens by fold.
- [Reporting dispersion](pilot/pilot-reporting-dispersion.md): evidence for NB2 and beta-binomial over Poisson and binomial under calendar baselines.
- [Donor PCR background](pilot/pilot-donor-pcr-background.md): background proxies for single-region US hold-outs.
- [Evaluation access](pilot/pilot-evaluation-access.md): earlier checks that touched 2018–2019 values, now complete.

### Synthetic experiments: [`synthetic/`](synthetic/)

- [Two-country renewal](synthetic/synthetic-two-country-renewal.md): end-to-end synthetic check of the renewal and observation code.
- [Initial-state sensitivity](synthetic/synthetic-initial-state-sensitivity.md), [PCR dispersion slices](synthetic/synthetic-pcr-dispersion-slices.md), [PCR readout sensitivity](synthetic/synthetic-pcr-readout-sensitivity.md).

### Data audits: [`audits/`](audits/)

**Surveillance: start here**

- [Surveillance audit 2013–2019](audits/surveillance-audit-2013-2019.md): the Japan NESID and US NREVSS sources, pins, and commands to reproduce the tabulations.
- [Weekly observations 2013–2019](audits/weekly-observations-2013-2019.md): the export columns and staging of the retrospective panel.
- [Weekly reporting QA](audits/weekly-reporting-qa-2013-2019.md): holidays, PCR screens and eligibility on the staged panel.

**Japan observation**

- [Observation comparability](audits/japan-observation-comparability-2013-2019.md)
- [Regional sentinel denominators](audits/japan-regional-sentinel-denominators.md)
- [Preliminary sentinel sites](audits/japan-preliminary-sentinel-sites-2013-2019.md)
- [Sentinel reporting history](audits/japan-sentinel-reporting-history-2013-2019.md)
- [Annual sentinel volume](audits/japan-annual-sentinel-volume-2013-2019.md)
- [NDB antigen billing](audits/japan-ndb-billing-comparison.md)
- [Hokkaido age mix](audits/hokkaido-weekly-notification-age-mix.md)
- [Okinawa age support](audits/okinawa-training-age-support.md)
- [Nursery enrolment](audits/japan-nursery-enrollment-2013-2019.md)
- [Japan–US annual reporting directions](audits/japan-us-annual-reporting-directions-2013-2019.md)

**US NREVSS**

- [Assay comparability](audits/nrevss-assay-comparability-2013-2019.md)
- [Adjacent assay agreement](audits/nrevss-adjacent-assay-agreement-2013-2019.md)
- [Annual assay uncertainty](audits/nrevss-annual-assay-uncertainty-2013-2019.md)
- [Annual positivity change](audits/nrevss-annual-positivity-change-2013-2019.md)
- [Annual weighting](audits/nrevss-annual-weighting-2013-2019.md)
- [Background testing](audits/nrevss-background-testing-2013-2019.md)
- [PCR uncertainty](audits/nrevss-pcr-uncertainty-2013-2019.md)
- [Replication vintage](audits/nrevss-replication-vintage.md)

**Demography and natality**

- [Demographic sources](audits/demographic-sources-2013-2019.md)
- [Natality sources](audits/natality-sources-2013-2019.md)
- [Territorial natality](audits/territorial-natality-2013-2019.md)
- [Committed daily demography](audits/daily-demography-committed-pilot.md)
- [Japan daily demography](audits/daily-demography-japan-pilot.md)
- [US daily population](audits/daily-population-us-pilot.md)

**Weather geography**

- [Japan ERA5 allocation receipt](audits/japan-era5-allocation-receipt.md)
- [Japan 2010 small areas](audits/japan-2010-small-area-sources.md)
- [US 2010 tabulation blocks](audits/us-2010-tabulation-blocks.md)

**Parked comparators: Canada and RSV-NET**

- Canada: [national vintages](audits/canada-national-rvdss-vintages.md), [early regions](audits/canada-rvdss-early-regions.md), [2017–2019 archive](audits/canada-rvdss-archive-2017-2019.md), [Delphi vintages](audits/canada-rvdss-delphi-vintages.md), [native-week support](audits/canada-rvdss-native-week-support.md), [Ontario vintages](audits/canada-rvdss-ontario-reporting-vintages.md), [Quebec lab location](audits/canada-rvdss-quebec-lab-location.md)
- RSV-NET: [timing support](audits/rsvnet-timing-support.md), [common winter protocol](audits/rsvnet-common-winter-protocol.md), [historical catchment](audits/rsvnet-historical-catchment.md), [Minnesota catchment](audits/rsvnet-minnesota-catchment.md)

### Archive

- [Analysis plan to 14 December 2026](archive/analysis-plan-2026-12-14.md): the full evidence log from before the reset. It is history, not a task list.
