# CLAUDE.md — agent onboarding

A production-like hybrid platform for one app (frontend + Node API + MySQL) across dev (Proxmox VM), test (k3s on Proxmox) and prod (ephemeral EKS), built entirely from this repo.

- **Source of truth:** `docs/PLAN.md` (architecture, phases, decisions D1–D6).
- **Where we stopped:** `docs/STATUS.md` (newest entry on top). Read it first in every session.
- Agents write code, tests, CI and doc drafts. The human decides, reviews and applies.

## Repo layout (current)

```
apps/frontend, apps/api-gateway    Node/Express apps, each with Dockerfile + `npm test`
db/migrations, db/seeds            SQL
docker-compose.yml, Makefile       local stack
infra/terraform/
  modules/proxmox-vm               the only VM module
  envs/proxmox-shared              shared Proxmox resources (cloud image download)
  envs/dev, envs/test              one root per env, local state for now (S3 in Phase 1)
infra/ansible/                     LEGACY roles/inventories from the manual setup; reworked in Phase 2
.github/workflows/ci.yml           path-filtered test + build-once to GHCR, `ci-ok` gate
docs/                              PLAN.md, STATUS.md, adr/
.claude/settings.json              permission deny rules (see Hard rules)
```

The target layout is in `docs/PLAN.md` § Repo layout. Don't create target directories before the phase that needs them.

## Conventions

- **Proxmox tags:** exactly `env-<env>` + `role-<role>`, e.g. `env-test`, `role-k3s-agent`. No other free-form tags. Ansible inventory groups are built from them.
- **VM ID = last octet of the static IP**, e.g. 192.168.1.201 → VM 201. Current: test-cp-01 .200, test-worker-01 .201, test-worker-02 .202, dev-01 .210. Gateway 192.168.1.1.
- **Images are pinned by date + checksum,** e.g. `noble-YYYYMMDD`, with `checksum` + `checksum_algorithm` on the download. Never `current/` or `latest`. Container images are deployed by **digest**.
- **No `file()`, `pathexpand()` or `~` paths inside modules.** Roots read files and pass values in as variables (e.g. `ssh_public_key`, used in modules as `trimspace(var.ssh_public_key)`).
- One Terraform root per env under `envs/`. Shared logic lives only in `modules/`. Every root has `versions.tf`, `providers.tf`, `variables.tf`, `main.tf` and `outputs.tf`. Commit `.terraform.lock.hcl`.
- **Branches:** `phaseN/<topic>`, `feat/`, `fix/`, `chore/`. Conventional commit messages. Never commit to `main` directly.

## Commands

```sh
# Terraform (per root: proxmox-shared | dev | test)
terraform -chdir=infra/terraform/envs/<root> fmt -check -recursive
terraform -chdir=infra/terraform/envs/<root> init -backend=false   # for validate only
terraform -chdir=infra/terraform/envs/<root> validate
terraform -chdir=infra/terraform/envs/<root> plan                  # read-only; paste output in PR

# Apps
(cd apps/<app> && npm ci && npm test)
docker compose up -d --build        # local stack: http://localhost:8080, API :3000
```

## Task loop

1. **Spec:** the human writes the goal and acceptance test (5–10 lines).
2. **Plan:** the agent proposes an approach. The human approves or corrects it **before any code**.
3. **Build:** the agent works on a branch and runs fmt / validate / tflint / linters / plan.
4. **PR:** the diff, with plan output in the description. The human reviews.
5. **Apply:** the human runs it. **Agents never apply.**
6. **Verify:** the agent runs the acceptance test (ssh, curl, a second plan showing no changes).
7. **Log:** the agent adds an entry to `docs/STATUS.md`.

## Definition of Done

- **A task** is done when its acceptance test passes after apply (step 6) and STATUS.md has an entry. A green plan alone is not done.
- **A phase** is done when the human has verified the phase's DoD in `docs/PLAN.md` § Phases and written one ADR in `docs/adr/`. Agents may draft ADRs; the human owns the decision.

## Hard rules: never

- Run `terraform apply` or `destroy` in any form (including `-chdir=…`, `plan -out` + `apply`, or via scripts/make). The same goes for commands that change state: `state rm|mv|push`, `import`, `taint`, `force-unlock`.
- Run `kubectl delete`. Run `ansible-playbook` without `--check`.
- Read, print, grep or copy `*.tfvars`, `*.tfstate*`, `.env` / `.env.*`, or Ansible vault files (`*vault*.yml`). That includes shell commands like `cat`/`grep` and `terraform output -json`/`terraform show` of state.
- Push to `main`, force-push, or push / open a PR without being asked.
- Hold, request or hard-code Proxmox/AWS credentials.

If a task needs one of these, **stop and hand it to the human** with the exact command to run.

`.claude/settings.json` enforces part of this. Its `Read`/`Edit` deny rules cover Claude's file tools, not the shell, and `ansible-playbook` is set to `ask`. The rules above apply regardless of what the settings happen to catch.

## Session log rule

**Every session ends with an entry in `docs/STATUS.md`,** even if nothing was finished. Put it at the top, under the header, in this format:

```
## YYYY-MM-DD — <short title>
**Done**     what changed (branches, PRs, commits)
**State**    what is applied / pending / broken right now
**Next**     the single next step, concrete enough to start cold
```

Every session after a break starts by reading `docs/STATUS.md` and `git log --oneline -15` and saying where we stopped.
