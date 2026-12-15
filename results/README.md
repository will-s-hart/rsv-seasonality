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

- the summary table and the command that reproduces it go in the PR description, the headline numbers in the milestone's section of [results](../notes/results.md), and the full write-up in a `reports/` file only for a result worth keeping;
- large outputs stay out of Git. Keep them in the runtime's persistent storage only if a later milestone needs them, and record their digest.

Label every result as synthetic or empirical. Results on held-out years (2018–2019) exist only after the pilot freeze ([R5](../notes/decisions.md#reset-14-december-2026)).
