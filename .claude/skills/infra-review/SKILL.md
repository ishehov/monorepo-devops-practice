---
name: infra-review
description: Review infrastructure changes (Terraform, Ansible, CI workflows, Helm/K8s) against this repo's conventions and hard rules. Use before opening a PR with infra changes, or when asked to review an infra diff or a terraform plan. Optional argument - a path, branch, or PR number; default is the current branch vs origin/main.
allowed-tools: Read, Grep, Glob, Bash(git diff:*), Bash(git log:*), Bash(git status:*), Bash(git fetch:*), Bash(gh pr diff:*), Bash(gh pr view:*), Bash(terraform fmt:*), Bash(terraform -chdir=* fmt:*), Bash(terraform -chdir=* validate:*), Bash(tflint:*)
---

# /infra-review

Review only. Do not fix anything unless the human asks afterwards.

## Scope
- No argument: `git diff origin/main...HEAD` plus uncommitted changes.
- A PR number: `gh pr diff <n>`. A path: changes under that path.
- If the human pasted `terraform plan` output, review it too (section D).

Read the whole changed file, not just the hunk, when a finding depends on context.

## Checklist

**A. Conventions (CLAUDE.md)**
- Proxmox tags are exactly `env-<env>` + `role-<role>`. No free-form tags like `devops`.
- VM ID equals the last octet of the VM's static IP.
- Cloud images are pinned by date and checksum (`checksum` + `checksum_algorithm`). No `current/`, no `latest`. Container images are deployed by digest.
- No `file()`, `pathexpand()` or `~` inside `modules/`. Values are passed in as variables.
- Each root under `envs/` has `versions.tf`, `providers.tf`, `variables.tf`, `main.tf`, `outputs.tf`. `.terraform.lock.hcl` is committed when providers change.
- Shared logic is in `modules/`, not copy-pasted across roots.

**B. Terraform hygiene**
- `terraform fmt -check` and `validate` are clean for each touched root. Run `tflint` if it's installed.
- Variables have `type` and `description`, `validation` where input is easy to get wrong, and `sensitive = true` on secrets.
- No hard-coded credentials, tokens, IPs that belong in variables, or provider config with secrets.
- Provider and module versions are constrained.

**C. Secrets and safety**
- No secret values in code, comments, examples, logs or the PR text.
- Nothing reads `*.tfvars`, `*.tfstate`, `.env*` or vault files in scripts or CI.
- No new path to `apply`/`destroy` outside the documented human/pipeline flow.

**D. Plan output (if provided)**
- List every `must be replaced` / `forces replacement` and the attribute that forces it.
- List every destroy. Flag any destroy the change did not obviously intend.
- Count changes vs what the diff should cause. Flag VM ID, IP, disk or `import_from` changes on existing VMs.

**E. CI / GitHub Actions**
- Actions pinned by full commit SHA with a `# vX.Y.Z` comment.
- `permissions` least-privilege per job. No `write` unless needed.
- `concurrency` set. New required jobs are wired into `ci-ok`.
- No secrets echoed, and no `pull_request_target` with checkout of PR code.

**F. Ansible / K8s (when present)**
- Idempotent tasks (no bare `command`/`shell` without `creates`/`changed_when`).
- Resources requests/limits and probes on workloads.

## Output
```
### Blockers
- path/file.tf:12 — what is wrong — why it matters — suggested fix
### Should fix
- ...
### Nits
- ...
### Checked and fine
- one line per checklist section with nothing to report
```
If there are no findings, say so explicitly. Don't pad.
