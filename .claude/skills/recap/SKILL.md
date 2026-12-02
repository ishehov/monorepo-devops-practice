---
name: recap
description: Say where we stopped. Reads docs/STATUS.md and git/PR state and summarises the current state and the single next step. Use at the start of every session after a break, or when asked "where were we?".
allowed-tools: Read, Bash(git log:*), Bash(git status:*), Bash(git branch:*), Bash(git fetch:*), Bash(gh pr list:*)
---

# /recap — where did we stop?

Read-only. Do not edit files, commit, or run Terraform/Ansible/kubectl.

## Gather
1. Read `docs/STATUS.md`. Take the **top entry** (newest) and note its date, Done, State and Next.
2. `git fetch -q` (skip silently if offline), then:
   - `git status --short --branch`
   - `git log --oneline -15 --all --decorate`
   - `git branch -vv --no-merged origin/main`
3. `gh pr list --state open` (skip if `gh` is not authenticated).
4. Skim `docs/PLAN.md` § Phases only far enough to name the current phase and its DoD.

## Compare
Find **drift** since the STATUS entry:
- commits on main or other branches newer than the entry's date
- uncommitted or untracked files (ignore `.vscode/`)
- open PRs, and branches not merged into main
- anything the entry says is "next" that already appears done in git

## Output (keep it under ~20 lines)
```
**Where we stopped** (STATUS YYYY-MM-DD): <one line>
**Phase:** <N — name>, DoD: <short>
**State:** <applied / pending / broken, from STATUS + git>
**Drift since the entry:** <bullets, or "none">
**Next:** <the single next step, concrete>
```
If STATUS.md and git disagree, say so plainly and trust git for what exists. Do not start the next step until the human confirms.
