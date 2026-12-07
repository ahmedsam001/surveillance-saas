# Contributing — how each member adds their work

## Golden rules

1. **Work only inside your component's folder** (see the table in `README.md`).
   Need a new folder? Open an issue or ask in the team chat first.
2. **Never commit data, model weights, or databases** — datasets live on
   Google Drive (`CV_Models_Datasets`), weights are shared as release files
   or Drive links. `.gitignore` blocks them; don't force-add.
3. **Contracts are shared** — anything another service consumes (event JSON,
   DB schema) lives in `shared/contracts/` or `data-engineering/db/` and
   changes there need a heads-up to the whole team.

## Workflow

1. Branch from `main`: `feature/<component>-<short-name>`
   e.g. `feature/master-agent-rules-engine`
2. Commit small, message in the form: `<component>: what changed`
   e.g. `inference: load active model version from registry`
3. Open a Pull Request into `main`, request review from the component owner
   affected — and from Ahmed for anything touching `data-engineering/`,
   `shared/contracts/`, or the DB schema.
4. PRs are merged after one approval. `main` must always stay runnable.

## Adding a new model/dataset (Data Engineering)

Datasets are versioned (`v1`, `v2`, …) and registered in
`data-engineering/db/seed.sql` (or a migration) with their audited counts
and QA report path. No dataset counts as done without a QA report in
`data-engineering/reports/qa/`.
