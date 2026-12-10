# Scheduled Codex checklist

Use this checklist with the [agent instructions](../AGENTS.md), [analysis plan](analysis-plan.md), and [repository workflow](../WORKFLOWS.md).

1. **Check access.** In the scheduled run's own environment and identity, confirm the intended repository and starting ref, read the relevant issue or repository file, and check that the required workspace and inputs are accessible. Check whether the run has an authorized write path for the requested destination. Prove write access with the actual deliverable and verify it as described below. A repository read establishes read access only. Record any failed or untested check.
2. **Choose one deliverable.** Follow an explicit request first. Otherwise, continue unfinished work for the identified owner using the plan's completion criteria. Check the current issue and replies, relevant branches and pull requests (including unmerged `torkel/` branches), and recent [reports](../Reports/) for overlap. Link to work that already satisfies the request and coordinate with the owner of active work before duplicating it. If a prior run recorded the same blocker, check whether it has changed before repeating work. Say which sources could be checked.
3. **Finish the selected task.** Keep working through recoverable failures until you verify the requested deliverable or encounter a specific blocker. Validate the result in the run environment before publishing and record the checks. Publish a standalone daily report without a PR. For shared changes, publish a topic branch if authorized to push and open a focused PR targeting `main` if authorized to open PRs. Post a GitHub issue comment when an authorized request specifically calls for one. If you lack permission to comment on the named issue or open the PR, use the [daily report and handoff guidance](../WORKFLOWS.md#daily-reports-and-issue-replies). Keep credentials, private storage locations, raw inputs, and private transcripts out of public outputs.
4. **Verify delivery.** Read the result back at the requested destination. For a pull request, check its URL, head commit, base branch, and changed files. For a branch handoff, check the published branch and exact commit, read back the report at its permalink, and verify that the report or permalink is visible at the agreed handoff destination before marking delivery complete. For a comment, reopen the issue and verify the posted text and comment permalink. If the response was delivered in a report, link the report and record any explicitly requested comment as pending. After an uncertain write, check the destination before retrying.
5. **Record the outcome.** Give the verified artifact link and validation scope, or record the exact blocked action, the observed error or missing dependency, any usable partial result, and the named owner's next action. For a branch handoff, record any missing tracking issue and who will supply it before opening the PR. If no agreed handoff destination is writable, record the specific blocker and use the agreed monitored report location or return the verified report link in the existing run result. Record the handoff as pending unless delivery was verified. Include the starting commit or snapshot identifier when available. Carry that status forward so the next run can resume it.

Describe evidence by where it was checked:

- **Supplied snapshot.** Name its ref or date and what it documents. A missing inventory entry means the snapshot has no record of it. Holdings outside that snapshot remain unknown until checked.
- **Run environment.** Say which inputs were directly accessible and which validations were actually run. For input provenance, say whether metadata and checksums were verified against the accessible files.
- **Remote repository.** Cite what GitHub currently shows, such as an issue comment or a pull request at a specific head commit. This confirms what is published there.

## Scratch space and Julia

Check available space for the checkout and generated files before cloning. `df -h . "${TMPDIR:-/tmp}"` shows whether the workspace and default temporary directory share a full filesystem. When the mounted checkout is stale, keep it intact and use an isolated clone of live `main`. If the workspace lacks space, use a writable scratch volume available to the runner and put command temporary files and the Julia depot there as well.

Choose `RSV_SCRATCH_ROOT` on that volume, `RSV_REMOTE` for the verified repository URL, and `RSV_JULIA` for the Julia executable. If Julia is absent from `PATH`, check the installed project toolchain before treating Julia validation as blocked.

```sh
scratch="$(mktemp -d "$RSV_SCRATCH_ROOT/rsv-run.XXXXXX")"
mkdir "$scratch/tmp" "$scratch/julia-depot"
export TMPDIR="$scratch/tmp"
export JULIA_DEPOT_PATH="$scratch/julia-depot:"
git clone --no-tags --single-branch --branch main "$RSV_REMOTE" "$scratch/repo"
git -C "$scratch/repo" rev-parse HEAD
(cd "$scratch/repo" && "$RSV_JULIA" --startup-file=no --project=. scripts/check_setup.jl)
```

If a large generated replay outlives the run, record its checksums and the recipe needed to recreate it. The run report should state any filesystem or launcher failure, which checkout and tools were verified, and whether the underlying capacity issue remains.
