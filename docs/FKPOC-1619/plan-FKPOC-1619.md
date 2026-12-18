# Plan — FKPOC-1619: Workflow detekterar potentiellt behov av repo-release

## Goal

A reusable GitHub Actions workflow in `rimfrost-workflows` that detects when a repo has
unreleased commits on main and notifies via Slack and a GitHub issue. Each service repo
opts in by calling the workflow on a nightly schedule.

## Notifications

- **Slack** — immediate visibility; posts to a configured channel when unreleased commits are found
- **GitHub issue** — persistent tracker opened when unreleased commits are detected, automatically closed when the repo is released (no unreleased commits remain)

## Schedule

Nightly at **22:00 Stockholm time** (`0 21 * * *` UTC). Runs after the working day so findings are visible at the start of the next morning.

---

## Steps

- [ ] **1. Create reusable workflow `detect-pending-release.yaml`**

  Add `.github/workflows/detect-pending-release.yaml` to `rimfrost-workflows`.

  Trigger: `workflow_call` with inputs:
  - `slack-channel` (string, required) — Slack channel to notify
  - `github-token` (string, required, secret) — for GitHub issue management
  - `slack-token` (string, required, secret) — for Slack notification

  Detection logic:
  - Find the latest release tag (`git describe --tags --abbrev=0` or `gh release list`)
  - Count commits on main since that tag (`git log <tag>..HEAD --oneline`)
  - If commits exist → notify; if none → ensure any open pending-release issue is closed

- [ ] **2. Slack notification step**

  When unreleased commits are found, post a Slack message to the configured channel:
  ```
  ⚠️ *<repo>* has unreleased commits on main
  Latest release: v1.2.3 (3 days ago)
  Unreleased commits: 7
  → https://github.com/Forsakringskassan/<repo>/compare/v1.2.3...main
  ```
  Use the `slackapi/slack-github-action` action.

  When no unreleased commits remain (after a release), no Slack message — the closed GitHub issue is sufficient.

- [ ] **3. GitHub issue management**

  Open a GitHub issue titled `🔔 Pending release — unreleased commits on main` when unreleased commits are detected, if no such issue is already open (avoid duplicates by searching for the title).

  Issue body should include:
  - Latest release tag and date
  - Number of unreleased commits
  - Link to the compare view (`<tag>...main`)

  Update the existing issue body on subsequent nightly runs if still open (keep count current).

  Close the issue automatically when the workflow detects zero unreleased commits (i.e. a release has happened).

- [ ] **4. Add calling workflow to a service repo**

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
        slack-token: ${{ secrets.SLACK_TOKEN }}
      with:
        slack-channel: '#rimfrost-release'
  ```

- [ ] **5. Verify end-to-end via `workflow_dispatch`**

  Trigger manually on `rimfrost-service-oul`, confirm:
  - Slack message appears in the correct channel
  - GitHub issue is opened (or updated if already open)
  - Running again after a release closes the issue

## Decisions

- Slack channel: `#rimfrost-release` (to be created)
- `SLACK_TOKEN`: needs to be created as a Slack App bot token (`xoxb-...`) and added as a GitHub org secret. See setup instructions in Jira FKPOC-1619.
- GitHub issue label: `release-pending`
