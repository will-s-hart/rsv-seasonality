# Generated results

Git ignores everything in this directory except this file.

## Layout

Write each run to `results/<entry-point>/<run-id>/`. Every empirical or synthetic run writes a `run.toml` containing:

- the code commit and any uncommitted-change flag;
- the Julia version and the environment `Manifest.toml` digest;
- SHA-256 digests of the inputs;
- every setting, including the model variant, observation laws, lag, screens, retained locations and periods;
- the random seeds and the number of starts;
- the start and end time;
- the convergence summary for each fit: objective and maximum |gradient| for each start.

## Sharing results

Results reach other people and agents in two ways:

- the summary table and the command that reproduces it go in the PR description, results of M7 items and numbers the manuscript cites in the milestone's section of [results](../notes/results.md), and the full write-up in a `reports/` file only for a result worth keeping;
- large outputs stay out of Git. Keep them in the runtime's persistent storage only if a later milestone needs them, and record their digest.

### Pinned files

Commit a generated file when both hold:

- a later step or the other side needs its exact bytes, such as a frozen fit or a blind prediction;
- it is small (under about 1 MB for the set) and holds no outcomes, restricted data or private paths.

Put the set in `data/pilots/<name>/` with a `SHA256SUMS`, a short README and a `-text` line in `.gitattributes`. Do this in the PR that proposes the pin, so that a freeze never pins a file only one side holds. Pin results by the digests of files a rerun reproduces (parameters, distributions) where you can: a `run.toml` carries timestamps, so its digest can't be reproduced. [M5 example](../data/pilots/m5-blind/README.md)

**Exception.** The manuscript's five main figures are committed as SVG in `manuscript/figures/`, and the supplement gives the command that made each one. Nothing else generated goes there.

Label every result as synthetic or empirical. Use 2018–2019 outcomes only as [D14](../notes/decisions.md#use-of-20182019-outcomes-after-m5-24-december-2026) allows.
