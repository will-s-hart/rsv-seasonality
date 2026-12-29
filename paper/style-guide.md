# Writing and figures for the RSV paper

## Writing

- **Define terms by what they measure.** Explain the reproduction number in
  words before using its symbol. Distinguish the climate multiplier before
  susceptible depletion from the effective reproduction number. Call the
  surveillance outcomes *reported cases* in Japan and *PCR test positivity*
  in the US. [Ogi-Gittins et al., Introduction, p. 2](https://ora.ox.ac.uk/objects/uuid:2fa553d2-ba98-4e4f-8d44-07c81799c703/files/rmk61rj07b#page=2)
- **Give each sentence one job.** Name what we compared, say what changed,
  then explain what the change means. Put the numbers beside the quantity and
  comparison they describe. [Hart et al., p. 2, London results under Fig. 1](https://ora.ox.ac.uk/objects/uuid:f349b5e9-9ef3-4624-84d7-53efcff4d827/files/rkk91fn46b#page=2)
- **Lead each Results subsection with its question or finding.** Put the
  observed outbreak patterns before the estimates. Give the model fit and
  the estimated climate effect separate sentences. In the Discussion, say
  how far the evidence supports the explanation and where an alternative
  remains plausible. [Loman and Baker, §3.7, pp. 20–22](https://arxiv.org/pdf/2510.14140#page=21)
- **Name what is uncertain.** State when the data allow several climate
  effects with similar likelihoods. Describe temperature and humidity
  jointly over conditions that occur. Use wording such as “the model
  estimates” for transmission and “the simulation suggests” for mechanisms.
  [Loman and Baker, §3.2, p. 10](https://arxiv.org/pdf/2510.14140#page=10)
  [Hart et al., Discussion, p. 2](https://ora.ox.ac.uk/objects/uuid:f349b5e9-9ef3-4624-84d7-53efcff4d827/files/rkk91fn46b#page=2)

## Figures and captions

- **Use a diagram for the model.** Show how daily weather and the
  susceptible population influence daily infections, and how those
  infections enter weekly surveillance. Put the renewal equation in
  Methods. [Ogi-Gittins et al., Fig. 1](https://ora.ox.ac.uk/objects/uuid:2fa553d2-ba98-4e4f-8d44-07c81799c703/files/rmk61rj07b#page=3)
- **Put comparable panels on matching scales.** Align weeks in observed
  and fitted series. Use separate axes with units for Japan and the US.
  Keep location order, line styles and scales consistent when showing the
  same quantity across models. Use points or bars for observations, lines
  for estimates and labelled bands or intervals for uncertainty. Check
  labels and line styles at print size and in greyscale.
  [Ogi-Gittins et al., Fig. 3A–B](https://ora.ox.ac.uk/objects/uuid:2fa553d2-ba98-4e4f-8d44-07c81799c703/files/rmk61rj07b#page=4)
  [Hart et al., Fig. 2B–C](https://ora.ox.ac.uk/objects/uuid:f349b5e9-9ef3-4624-84d7-53efcff4d827/files/rkk91fn46b#page=3)
- **Put fit, recovery and uncertainty where the reader can compare them.**
  Place the known effect beside the estimates for simulated data and
  distinguish it by line style. For reported series, put the estimated
  climate effects beside the fits and keep uncertainty from resampling
  distinct from variation among fits with similar likelihoods.
  [Ogi-Gittins et al., Fig. 2A, C–D](https://ora.ox.ac.uk/objects/uuid:2fa553d2-ba98-4e4f-8d44-07c81799c703/files/rmk61rj07b#page=4)
  [Loman and Baker, Fig. 2A–C](https://arxiv.org/pdf/2510.14140#page=10)
- **Make each caption readable with the figure alone.** Open with the
  comparison, then identify each panel, population, period, symbol or line
  and interval. State the climate multiplier's reference value and what
  blank areas mean. [Hart et al., Fig. 1 caption](https://ora.ox.ac.uk/objects/uuid:f349b5e9-9ef3-4624-84d7-53efcff4d827/files/rkk91fn46b#page=2)
- **Keep panels focused on the question.** Summarise the comparison in
  the main figure. Put the full location plots, numerical settings and
  detailed sensitivity checks in Methods or the supplement. Bring back any
  sensitivity that changes the conclusion.
  [Loman and Baker, Fig. 7 and end of §3.7](https://arxiv.org/pdf/2510.14140#page=23)
  [Hart et al., Discussion, p. 2, spline check](https://ora.ox.ac.uk/objects/uuid:f349b5e9-9ef3-4624-84d7-53efcff4d827/files/rkk91fn46b#page=2)

## Replace pilot and project terms

Use the same plain descriptions of models, data and comparisons as in
[Loman and Baker, §3.7](https://arxiv.org/pdf/2510.14140#page=22) and
[Ogi-Gittins et al., §§2.2–2.3](https://ora.ox.ac.uk/objects/uuid:2fa553d2-ba98-4e4f-8d44-07c81799c703/files/rmk61rj07b#page=5).

| Pilot wording | Paper wording |
| --- | --- |
| Shared neural, country-mixed | Neural climate effect shared across locations, or climate effect that differs by location, as applicable |
| Harmonic reference | Model with annual and six-monthly seasonality and no climate effect |
| Weather support, occupied cells | Weather conditions that occurred, cells with observed days |
| Own dispersion, dispersion anchor | Each model's estimated dispersion, or the same dispersion fixed at the stated estimate |
| Fold, blind transfer | Group of locations left out, or prediction for locations left out of fitting |
| Pinned fit, frozen comparison | Saved fit, or comparison specified before evaluation |
| Promotion, arm, M or D number | What the neural network adds, model or scenario name, or the decision itself |
