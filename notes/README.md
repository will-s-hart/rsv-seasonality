# Notes

## Core documents

| Document | Use it for |
| --- | --- |
| [Analysis plan](analysis-plan.md) | Milestone definitions, owners, order and parked work; live status is in the tracking issues |
| [Results](results.md) | Current headline results by milestone |
| [Decisions](decisions.md) | Settled choices, reset rules, pre-freeze defaults and proposals waiting on people |
| [Modelling methodology](modelling-methodology.md) | Scientific design: hypothesis, renewal model, observation links, comparators, transfer protocol |
| [Draft pilot manuscript figures](pilot/pilot-manuscript-figures.md) | Main and supplementary figure order, captions and rendering instructions |
| [Checks behind the paper's claims](pilot/pilot-manuscript-checks.md) | Specifications of the M7 checks |
| [Data sources](data-sources.md) | Acquisition routes and the staging of the pilot weather |
| [Literature review](literature-review.md) | Evidence on climate, behaviour and RSV seasonality |
| [UDE types considered](ude-types-considered.md), [introduction to UDEs](introduction-to-udes.pdf) | Background on universal differential equations |
| [Archive](archive.md) | Where the pre-reset audits, reports and scripts went |

## Records

These are dated reference records. The work in them is finished or parked. Cite them as evidence. Don't extend them unless a current milestone needs it, as [R1](decisions.md#reset-14-december-2026) requires.

### Pilot design: [`pilot/`](pilot/)

- [Freeze packet](pilot/pilot-freeze-packet.md): input pins, fold support and the open freeze decisions. M4 replaces it with a one-page freeze record.
- [Geographic hold-outs](pilot/pilot-geographic-holdouts.md): fold definitions, observation files for fitting and tuning, and the screens by fold.
- [Reporting dispersion](pilot/pilot-reporting-dispersion.md): evidence for NB2 and beta-binomial over Poisson and binomial under calendar baselines.
- [Donor PCR background](pilot/pilot-donor-pcr-background.md): background proxies for single-region US hold-outs.
- [Evaluation access](pilot/pilot-evaluation-access.md): earlier checks that touched 2018–2019 values, now complete.

### Synthetic experiments: [`synthetic/`](synthetic/)

- [Neural promotion under linear truth](synthetic/synthetic-linear-promotion.md) compares tuning gains with recovery of a known weather response.

- [Two-country renewal](synthetic/synthetic-two-country-renewal.md): end-to-end synthetic check of the renewal and observation code.
- [Initial-state sensitivity](synthetic/synthetic-initial-state-sensitivity.md), [PCR dispersion slices](synthetic/synthetic-pcr-dispersion-slices.md), [PCR readout sensitivity](synthetic/synthetic-pcr-readout-sensitivity.md).

### Archive

The data audits, the pre-reset evidence log and the per-run reports are at the [archive tag](archive.md). Rerun committed code rather than excavating them ([R2](decisions.md#reset-14-december-2026)).
