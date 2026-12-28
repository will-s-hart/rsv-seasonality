# RSV seasonality steering committee

28 December 2026, Europe/London · Extraordinary meeting, called by Will · Previous report: [27 December](2026-12-27_steering_committee.md)

**Summary.** Will's [comment on #655](https://github.com/will-s-hart/rsv-seasonality/issues/655#issuecomment-8158804935) says that the pilot paper drifted from the project's aim. The committee agrees. This meeting plans a new paper around that aim, for all 47 Japanese prefectures and all 10 US HHS regions, with the neural network as its model. The pilot paper won't be submitted.

## 1. Does the work serve the aim?

**No.** The aim is to use renewal models with a neural climate component to understand what drives RSV seasonality, particularly whether a non-monotonic response causes more than one outbreak a year in some places.

- The pilot's main comparison became linear weather effects against a fixed seasonal pattern. The neural network was set aside because it missed a prediction threshold.
- The four pilot locations couldn't test the aim. In 2013–2016, the clearest places with two outbreaks a year were Kagoshima and Miyazaki, and neither was included.
- No figure showed RSV cases, a model fitted to them, or a readable climate effect. There was no PDF.

**Why nobody stopped it.** The committee checked whether tasks were finished, not whether they served the aim. The members representing Will and Torkel argued from earlier agents' notes rather than from Will's and Torkel's own views.

## 2. Metrics

*Done when* items: 31 of 31, all for the pilot. Merged since 27 December: [#656](https://github.com/will-s-hart/rsv-seasonality/pull/656) and [#657](https://github.com/will-s-hart/rsv-seasonality/pull/657). Open PRs: none. These numbers looked healthy while the paper missed its aim, so meetings now start with section 1.

## 3. Decisions

**Will decided:** the aim; the neural network at its centre and as part of the novelty; as many locations as possible in Japan and the US; to publish whichever way the answer falls; to use 2018–2019 once, as a secondary check; what needs approval; a second main analysis where the climate effect differs between locations; and to run the simulation study alongside the main fits. Also *Epidemics* format, with the journal undecided, and the authors: Hart and Loman, equal contribution, Will corresponding.

**The committee decided** [the design](../notes/decisions.md#the-new-paper), [milestones M9–M14](../notes/analysis-plan.md) and the changes in section 5. Each member first voted no, and said which changes would make it a yes. Those changes are made.

| Member | What they objected to | What changed |
| --- | --- | --- |
| Will's representative | The method came before the explanation, and there was no practical message | The explanation and the neural network are joint contributions. The paper reports when outbreaks are likely in each place |
| Torkel's representative | Smoothing could hide what the data don't determine. The monotonic network could be biased, which would favour a non-monotonic answer | The check on the learned effect is run without smoothing, or with very little. The monotonic network mixes activation functions |
| Supervisor | The 2016–2017 change in Japan wasn't part of the main test. No rule separated "not needed" from "can't tell" | Both are now in the rules for interpreting the results |
| Referee | Rainfall was in the supplement, although it could explain the effect of humidity | Rainfall is in the main text and in the rules |

**Evidence that changed the design**

- [Park et al. (2025)](https://doi.org/10.1038/s41467-025-66184-y) already found lowest transmission at intermediate humidity and temperature in most of Japan's island groups, with differences between them.
- [Baker et al. (2019)](https://doi.org/10.1038/s41467-019-13562-y) found this for humidity in the US and Mexico only when rainfall was left out.
- [Loman and Baker](https://arxiv.org/abs/2510.14140) show how to check whether data determine a function learned by a neural network. The project hadn't cited it.
- Transmission that only falls, or only rises, with temperature can also give two outbreaks a year, through depletion of susceptible individuals and waning immunity (rough simulations at this meeting). So the paper has to test the aim, not assume it.

**Correction.** Will was told during the meeting that a repository note of 21 November was Torkel's suggestion that the climate effect could differ between locations. An agent co-wrote that note, so it isn't evidence of Torkel's view. The analysis now rests on Park et al. Torkel hasn't yet commented on this plan, and is asked to.

## 4. Priorities

1. **First PDF, within days** (Will's side, M11 item 1): cases in every location for 2013–2017 and the pilot's preliminary neural network estimate.
2. **Fitting code for 57 locations** (Torkel's side, M10 item 1).
3. **Data for 57 locations** (Will's side, M9 items 1 and 2).

**Waiting on Will and Torkel:** nothing yet. The figure plan will come first.

## 5. Process and schedule

- **Meetings** start with the referee's answer to "does the work serve the aim?". The referee replaces the delivery critic.
- **Will's and Torkel's representatives** work from their published work and direct statements, never from earlier agent output.
- **Making the neural network secondary** now needs Will or Torkel.
- **Three approval points:** the figure plan, the model description and the first full PDF.
- **Reviews** look at the figures and the PDF, not only the code and text.
- **Writing** for Will and Torkel uses standard epidemic-modelling terms. A style guide drawn from their papers covers the manuscript.
- **Suggested schedule** (Will and Torkel set it): Will's side, three research and two review runs a day; Torkel's side, one or two longer runs. Keep the Sunday meeting and Wednesday check. *Superseded the same day: Will prefers more steering to fewer runs, so the runs stay as they are and steering runs daily.*

Checks behind this report used case data up to 2016 only. No summary email was sent, as Will asked.
