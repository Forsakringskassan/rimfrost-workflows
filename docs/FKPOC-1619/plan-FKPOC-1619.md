# Plan — FKPOC-1619: Workflow detekterar potentiellt behov av repo-release

## Goal

A reusable GitHub Actions workflow in `rimfrost-workflows` that detects when a repo has
unreleased commits on main and opens/updates/closes a GitHub issue. Each service repo
opts in by calling the workflow on a nightly schedule.

Slack notification is deferred until a `SLACK_TOKEN` org secret can be set up by an org admin.

## Notifications

- **GitHub issue** — persistent tracker opened when unreleased commits are detected, updated each nightly run, automatically closed when the repo is released

## Schedule

Nightly at **22:00 Stockholm time** (`0 21 * * *` UTC). Runs after the working day so findings are visible at the start of the next morning.

---

## Steps

- [ ] **1. Create reusable workflow `detect-pending-release.yaml`**

  Add `.github/workflows/detect-pending-release.yaml` to `rimfrost-workflows`.

  Trigger: `workflow_call` with inputs:
  - `github-token` (string, required, secret) — for GitHub issue management

  Detection logic:
  - Find the latest release tag (`gh release list --limit 1`)
  - List commits on main since that tag (`git log <tag>..HEAD --oneline`)
  - If commits exist → open or update GitHub issue
  - If no commits → close any open pending-release issue

- [ ] **2. GitHub issue management**

  Open a GitHub issue titled `🔔 Pending release — unreleased commits on main` when unreleased commits are detected, if no such issue is already open (search by label `release-pending` to avoid duplicates).

  Issue body should include:
  - Latest release tag and date
  - Number of unreleased commits
  - Link to the compare view (`<tag>...main`)

  Update the existing issue body on subsequent nightly runs if still open (keep count current).

  Close the issue automatically when the workflow detects zero unreleased commits.

- [ ] **3. Add calling workflow to a service repo**

  Add `.github/workflows/detect-pending-release.yaml` to `rimfrost-service-oul` as the first adopter:
  ```yaml
  on:
    schedule:
      - cron: '0 21 * * *'   # 22:00 Stockholm
    workflow_dispatch:         # allow manual trigger for testing

  jobs:
    detect-pending-release:
      uses: Forsakringskassan/rimfrost-workflows/.github/workflows/detect-pending-release.yaml@main
      secrets:
        github-token: ${{ secrets.GITHUB_TOKEN }}
  ```

- [ ] **4. Verify end-to-end via `workflow_dispatch`**

  Trigger manually on `rimfrost-service-oul`, confirm:
  - GitHub issue is opened (or updated if already open)
  - Running again after a release closes the issue

## Decisions

- GitHub issue label: `release-pending`
- Slack notification: deferred — requires `SLACK_TOKEN` org secret (needs org admin)
