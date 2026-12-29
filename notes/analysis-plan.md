# Analysis plan

Reset 28 December 2026, after Will's answer to [#655](https://github.com/will-s-hart/rsv-seasonality/issues/655#issuecomment-8158804935). It defines the aim, the milestones, who owns them and what we are not doing. Keep it under 18 KB (CI checks).

- **Live status** is in each milestone's tracking issue ([all tracking issues](https://github.com/will-s-hart/rsv-seasonality/issues/?q=is%3Aopen+label%3Atracking)). The review role updates it when a PR merges.
- **Settled choices and proposals** are in [decisions](decisions.md).
- **Scientific design** is in [methodology](modelling-methodology.md). Where it differs from [the paper's design](decisions.md#the-paper-28-december-2026), the design in decisions wins.
- **Pilot results** are in [results](results.md).

**How to use it.** Take the first item in the [queue](#queue) that is unblocked, on your side and not already taken. When there is none, end the run without pushing. Research PRs don't edit this file. Only Will, Torkel or the steering meeting changes a milestone's definition. The drift and planning checks may also add or split queue items, change the order and stop points, and add to the parked list, until the next meeting confirms or reverts it.

## Aim

Only Will or Torkel edits this section.

> using renewal models with a neural climate component to understand the climate drivers of rsv seasonality, particularly identifying a non-monotonic response driving multiple annual outbreaks in some locations

That is Will's wording, from #655. In the committee's words, the question for the paper is: **can the effect of climate on transmission explain why some places have two RSV outbreaks a year and others have one, and does that require transmission to be higher in both cold, dry and hot, humid conditions than in between?**

- **The question is fixed, but the answer isn't.** If a non-monotonic effect turns out not to be needed, or the data can't tell us, the paper says so.
- **The neural network is the paper's model.** Its estimate of the climate effect is the main result. Simpler models show how strongly to interpret it; a better fit or prediction from one of them doesn't replace it. The paper also shows what the network adds.
- **Two outbreaks a year don't prove a non-monotonic effect.** Depletion of susceptible individuals and waning immunity can sometimes produce two outbreaks a year even when transmission only falls, or only rises, with temperature. The paper has to test this.

## How the paper answers it

| Part | Question | Analysis | Main figure |
| --- | --- | --- | --- |
| A | Where are there one or two outbreaks a year? | Reported cases in all 57 locations | Model diagram; case time series and a map |
| B | How does transmission depend on climate? | Fit the renewal model with a neural network for the climate effect: first the same everywhere, then able to differ between locations. Compare with a version in which the effect must be monotonic | Estimated climate effect, with uncertainty, in all locations together and by location |
| C | Does that explain the second outbreak? | Simulate the fitted model with the climate effect changed or removed | Reproduction number, susceptible proportion and cases through the year |
| D | What does the neural network add? | Compare it with simple formulas, on simulated data where the true climate effect is known and on the real data | Errors in the estimated climate effect and in outbreaks a year |
| E | Could something else explain it? | Fit alternative models, and check on simulated data how often the method is misled | Comparison of the alternatives |

The model and comparisons are described in [decisions](decisions.md#the-paper-28-december-2026).

## Finished milestones

| Milestone | Outcome | Tracking |
| --- | --- | --- |
| <a id="m1-fitting-pipeline-on-main"></a>**M1** Fitting pipeline | One documented command fits a named variant and writes a run record | [#423](https://github.com/will-s-hart/rsv-seasonality/issues/423) |
| <a id="m2-comparator-ladder-on-training-and-tuning-years"></a>**M2** Comparator ladder | Seasonal, linear-weather and neural network models fitted to 2013–2016 and compared on 2017 | [#424](https://github.com/will-s-hart/rsv-seasonality/issues/424) |
| <a id="m3-recovery-on-the-pilot-weather"></a>**M3** Recovery on the pilot weather | Tests on simulated data, and the pilot's rule for preferring the neural network | [#425](https://github.com/will-s-hart/rsv-seasonality/issues/425) |
| <a id="m4-pilot-freeze-decision-by-will-and-torkel"></a>**M4** Pilot freeze | The pilot's [analysis plan](decisions.md#pilot-freeze), fixed in advance | [#108](https://github.com/will-s-hart/rsv-seasonality/issues/108) |
| <a id="m5-held-out-evaluation-only-after-m4"></a>**M5** Held-out evaluation | The planned comparison with 2018–2019 data, independently recomputed ([report](../reports/2026-12-22_will_m5_held_out_evaluation.md)) | [#426](https://github.com/will-s-hart/rsv-seasonality/issues/426) |
| <a id="m6-interpretation-after-m5"></a>**M6** Interpretation | Response surfaces, country contrasts, timing scenario, rainfall comparison and [draft figures](pilot/pilot-manuscript-figures.md) | [#427](https://github.com/will-s-hart/rsv-seasonality/issues/427) |
| <a id="m7-checks-behind-the-papers-claims"></a>**M7** Checks behind the paper's claims | The [specified](pilot/pilot-manuscript-checks.md) post hoc checks of what M5 can support. C2, C3, C5 and C6 each weakened part of the claim ([results](results.md#m7-checks-behind-the-papers-claims)) | [#626](https://github.com/will-s-hart/rsv-seasonality/issues/626) |
| <a id="m8-pilot-manuscript-draft"></a>**M8** Pilot manuscript draft | A complete draft of the four-location pilot, in `manuscript/`. Will asked on 28 December for a different paper ([D16](decisions.md#the-paper-28-december-2026)), so it won't be submitted. Its results become one supplement table | [#627](https://github.com/will-s-hart/rsv-seasonality/issues/627) |

## Current milestones

One side leads each milestone and sees it through. The other side helps by PR. Numbers continue from the pilot.

### M9. Data for 57 locations

- **Led by:** Will's side. **Needed for:** A–E.
- **Done when:**
  1. One command prepares daily temperature, humidity and rainfall, population and births, and weekly surveillance data for all 47 prefectures and all 10 HHS regions, and the fitting code can read them.
  2. The first PR fixes the file format, including the states within each HHS region and their populations, so that M10 can work to it.
  3. One table lists the weeks, missing days and population for each location, and one map shows the weather. A location whose data can't be prepared is listed with the reason, and doesn't delay the others.
- **How:** use one gridded population dataset and one set of boundaries for every location, and one download from the ERA5 source the pilot used. Compare the pilot locations with their earlier weather once. Exclude a location only if its weather, population or testing data are missing, never because of its case pattern. HHS Region 2 uses New York and New Jersey only; other regions with territories use their states only.
- **Limits:** don't audit data sources. Leave the 2018–2019 case data out of the files ([D18](decisions.md#use-of-20182019-outcomes-in-the-new-locations-28-december-2026)).

### M10. Fitting code for 57 locations

- **Led by:** Torkel's side. **Needed for:** B. If nothing is pushed within two of Torkel's runs, or by 4 January, Will's side takes it.
- **Done when:**
  1. Gradients are calculated separately for each location, and the average climate effect is calculated once per likelihood evaluation instead of once per location. The gradients match the old ones and the pilot fits are reproduced. No location names are fixed in the code.
  2. The code can fit the neural network, the version whose climate effect differs between locations, the monotonic version, the version lowest at intermediate conditions and the simple formulas, with optional rainfall and a baseline that can change once. Rapid changes in the climate effect are penalised. Torkel's side proposes the network's size. For HHS regions, it averages the climate effect over states, not the weather.
  3. A fit to simulated data from 57 locations converges, and its run time is reported.
  4. One figure shows a **preliminary** fit of the neural network model to the four pilot locations in 2013–2017: reported and fitted cases beside the estimated climate effect. Show it to Will and Torkel, but don't wait for them.

### M11. Figure plan, writing style and PDF

- **Led by:** Will's side. **Needed for:** presenting A–E.
- **Done when:**
  1. **First, within days:** `paper/` builds a PDF in *Epidemics* format from one LaTeX source, showing 2013–2017 cases in every location and the pilot's saved neural network estimate, marked preliminary. Will and Torkel are sent it. CI builds the PDF on every PR that changes `paper/` and attaches it. The review role may merge the PR that adds this CI job.
  2. `paper/style-guide.md`, at most two pages, describes how Hart and Loman write and draw figures: terminology, sentences, structure, figure types, captions, and what they leave out of a figure. Each point cites an example from the [papers below](#papers-for-the-style-guide). It also lists the pilot's terms to avoid, with what to write instead.
  3. A one-page figure plan, in that PDF, sketches each main figure and says in one sentence what it would show, for each possible answer to the question.
- **Approval 1:** Will or Torkel approves the figure plan.

### M12. Model description and simulation study

- **Led by:** Will's side, using M10's code. Torkel's side leads part D and writes the neural network section. **Needed for:** D and E.
- **Done when:**
  1. A model description, at most two pages and readable as a Methods section, fixes the models, priors, penalties, cross-validation, how outbreaks are counted, how the simulation study works, how results will be interpreted, how we check that the data determine the climate effect, and the 2018–2019 comparison. It meets [D15](decisions.md#checks-before-any-future-freeze-27-december-2026) and lists any choice influenced by the preliminary fits.
  2. The conclusion of the abstract is drafted for each possible answer.
  3. The [simulation study](decisions.md#simulation-study), run alongside M13, shows how often the method finds a non-monotonic climate effect when there isn't one (aim: at most 5% of the time) and when there is a moderate one (aim: at least 80%). If we miss an aim, the paper claims less. Don't run more simulations, or adjust the method until it passes.
  4. Part D is reported: how well the network and the simple formulas recover a known climate effect.
- **Approval 2:** Will or Torkel approves the model description (items 1 and 2). It doesn't wait for the simulations.

### M13. Main analysis

- **Led by:** Torkel's side for the fits; Will's side for the simulations and predictions. **Answers:** A–E. **Starts after** approvals 1 and 2.
- **Done when:**
  1. Every model in the description, starting with the two main analyses, is fitted to 2013–2017 data from all available locations, with uncertainty and cross-validation.
  2. The first joint fit is shown to Will and Torkel as one figure: reported cases, fitted cases and the estimated climate effect. Work continues meanwhile.
  3. For each location, we report the number and timing of outbreaks, with uncertainty, when the climate effect is changed or removed.
  4. Once the fitted models are final, they are compared once with the 2018–2019 data from the 53 new locations.
  5. Once the simulation study is finished, the results are interpreted as the model description says: a non-monotonic effect is supported, isn't needed, or can't be determined from these data.

### M14. The paper

- **Led by:** both; Will's side holds the source. **Answers:** the whole aim.
- **Done when:** the figures follow the approved plan, the text follows the style guide, a reviewer has read the PDF against the aim, and Will or Torkel accepts it.
- **Approval 3:** the first full PDF goes to Will and Torkel before any polishing. The journal is undecided. The authors are Hart and Loman, with equal contribution and Will corresponding.

### Queue

**Before approval 2,** fit models to real case data from the four pilot locations only. Use simulated data for the others.

For M12 preparation, propose the rules for Methods and implement them on simulated inputs. Use supplied examples of fits, peaks or summaries where needed. Leave the study and main fits until approvals 1 and 2.

**Will's side**

1. M9 (A–E). Finish the fitting reader and stage remaining population, births and final Japanese notifications and sentinel counts as available.
2. M11 (A–E). Finish the style guide and figure plan for approval 1.
3. M12 (D, E). Finish the [simple-model comparison](decisions.md#checks-before-any-future-freeze-27-december-2026), draft Methods, abstract endings, outbreak counter, surveillance simulator and detection summary.
4. M12 (E). For prediction in neighbouring locations left out together, define the groups, assign local parameters from retained locations alone and compare paired weekly scores.
5. M12 (A, C). Compare reported and expected cases per sentinel or PCR positivity. Use the outbreak counter for the map and timing results. Keep unavailable years and undefined second-to-first peak ratios distinct from zero.
6. M12 (D, E). Generate daily transmission for the [simulation scenarios](decisions.md#simulation-study) to feed the surveillance simulator. Propose the moderate effect and separate calibration from evaluation.
7. M12 (C). Simulate the four [changes to climate or susceptibility](decisions.md#the-paper-28-december-2026) for the second-outbreak figure. Specify how to remove the hot, humid rise and adjust the baseline with susceptibility fixed.
8. M12 (B, C). Resample consecutive weeks together across neighbours, keeping the renewal model in time order. Use supplied refits to estimate uncertainty in outbreak counts and dates. Distinguish absent peaks from missing dates.
9. M12 (B, E). Propose how many outbreak counts must agree and how close the fits must be. Test the three conclusions on supplied summaries, including rainfall, the Japanese baseline change, better monotonic predictions and missing evidence.
10. M12. Combine the methods for approval 2. Run the study with M9 and M10 alongside M13.
11. M13. Simulations and predictions.

**Torkel's side**

1. M10 (B). Compute gradients by location and remove fixed location names. Match previous gradients and fits.
2. M10 (B). Average state log climate effects by daily population under the [working default](decisions.md#proposed). Compute the training mean once per evaluation. Test gradients with unequal populations.
3. M10 (B). Propose network size. Implement free and monotonic networks with mixed activations, both monotonic directions, common smoothing selection and an optional unrestricted rainfall effect. Compare fits on simulated monotonic data.
4. M10 (B). Add one penalised input per location for the figure comparing shared and local climate effects.
5. M10 (D, E). Implement the agreed formulas, response lowest at intermediate conditions and one-off Japanese baseline change for the model comparisons.
6. M10 (B). Preliminary four-location fit and figure.
7. M10 (B). Time the fit to simulated data from 57 locations and report convergence.
8. M12 (B, E). Define and compute both rises from a minimum over observed combinations of temperature and humidity for the detection summary. Leave the result unresolved where data are sparse.
9. M12 (B). Write the network section including size and penalties.
10. M12 (D). Measure errors in centred climate effects and annual outbreak counts against known values for the same simulated locations and years. Report part D with the study.
11. M13. Main fits after approvals 1 and 2.

## Papers for the style guide

Open-access full text, by PubMed Central ID.

- **Hart:** PMC12403081 (climate variability, 2025; closest in topic), PMC11221504, PMC10576149, PMC12475144, PMC8967386, PMC8195606, PMC8843191; and, for *Epidemics* itself, [Ogi-Gittins et al. (2024)](https://doi.org/10.1016/j.epidem.2024.100773), if it can be read.
- **Loman:** [Loman and Baker](https://arxiv.org/abs/2510.14140) (neural networks inside mechanistic models; closest in topic), PMC13578229, PMC10431680, PMC10584191.

## Parked work

Don't work on these topics without a steering decision or a request from Will or Torkel. Close PRs on these topics, keeping their branches.

- **More work on the pilot's results:** new scores, checks, figures or text for `manuscript/`, and uses of the four pilot locations' 2018–2019 outcomes outside [D14](decisions.md#use-of-20182019-outcomes-after-m5-24-december-2026).
- **Other countries** (Will chose Japan and the US for this paper), including Canada ([#107](https://github.com/will-s-hart/rsv-seasonality/issues/107)), and territorial demography for HHS regions ([#50](https://github.com/will-s-hart/rsv-seasonality/issues/50)).
- **Audits:** release, revision and vintage history ([#34](https://github.com/will-s-hart/rsv-seasonality/issues/34)), ERA5 provenance ([#22](https://github.com/will-s-hart/rsv-seasonality/issues/22)), further demography refinement, and verification tooling.
- School and childcare calendars, enrolment and attendance. The paper discusses them as a limitation.
- RSV-NET hospitalisation timing references.
- Searching for the original records of archived runs. Rerun instead.

Open decisions are the "Proposed" entries in [decisions](decisions.md#proposed). Steering decides them or escalates them ([pipeline](../WORKFLOWS.md#decisions)).
