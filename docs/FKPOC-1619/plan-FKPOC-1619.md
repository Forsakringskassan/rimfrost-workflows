# Plan FKPOC-1619 — Centralized scheduled workflow: detect unreleased Rimfrost repos

## Goal

A scheduled workflow running in `rimfrost-workflows` itself that scans all non-archived
Rimfrost repos and identifies repos with unreleased changes — i.e. commits on `main` that have
not yet been tagged with a release. Posts findings to Slack.

Requires no changes in individual service repos. Gives ecosystem-wide visibility into which
repos are sitting on unreleased work.

## Steps

- [x] **1. Add scheduled workflow**
  File: `.github/workflows/check-unreleased-repos.yaml`
  Trigger: `schedule` (e.g. weekday mornings) + `workflow_dispatch`
  - Uses GitHub API to list all non-archived repos in the `Forsakringskassan` org with prefix `rimfrost-`
  - For each repo: fetches latest release tag and latest commit SHA on `main`
  - Compares — if commits exist on `main` after the latest tag, the repo is considered unreleased
  - Aggregates findings

- [ ] **2. Add Slack notification step**
  - If findings exist: posts a Slack message listing each unreleased repo with a link and commit count
  - If nothing unreleased: no message (or optional green summary)
  - Secret: `SLACK_WEBHOOK_URL` stored in `rimfrost-workflows` repo secrets

- [ ] **3. Update README**
  Document the new workflow, the Slack secret requirement, and how to trigger manually.

## Decisions needed

- Schedule cadence (daily? weekdays only? specific time?)
- Slack channel target
- Whether to post a "all clear" message or stay silent when nothing is unreleased

## Relationship to other steps

| Step | Ticket | Description |
|------|--------|-------------|
| 1 | FKPOC-1618 | Per-repo reusable workflow, checks released version drift |
| 2 | FKPOC-1619 (this) | Centralized scheduled workflow, detects unreleased repos, posts to Slack |
| 3 | TBD | Per-repo triggered workflow, checks if pom deps reference repos with unreleased changes |
