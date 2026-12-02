# Status log

**Rule: every session ends with an entry here, even if nothing was finished.** Newest on top. Format: `## YYYY-MM-DD — title`, then **Done** / **State** / **Next** (see CLAUDE.md § Session log rule).

## 2026-12-02 — Phase 0: agent tooling (part 2)
**Done**
- Part 1 merged: PR #19 (`phase0/foundation`), PR #20 (`wip/terraform-fixes`).
- PR #21 (`phase0/agent-tooling`, open, not merged):
  - Hooks: `guard-bash.sh`, a PreToolUse string guard for the hard rules (48-case test), and `tf-fmt-validate.sh`, which runs fmt + validate after `.tf` edits.
  - Skills: `/recap` and `/infra-review`.
  - CI: lint gates (terraform fmt/validate/tflint, checkov, trivy, actionlint/shellcheck + guard tests) behind `ci-ok`, `concurrency`, and all actions SHA-pinned (existing ones kept on their current major).
  - `dependabot.yml` configured (actions, npm, docker), ADR template, CLAUDE.md updated.
- Fixed real findings from the new gates: body-parser 1.20.8 → 1.20.9 (HIGH CVE) in both apps, and a stale frontend lockfile.
- `claude -p "/recap"` in a fresh session gave a correct summary.

**State**
- PR #21 CI: `CI OK` is green, as are all blocking jobs. ansible-lint is red but non-blocking: 38 findings in the legacy roles, mostly `yaml[new-line-at-end-of-file]` and `var-naming[no-role-prefix]`. It shows as a failed check in the PR, so branch protection should require **only `CI OK`**.
- Module `ssh_public_key` has a `tflint-ignore` until Phase 1 replaces `file()` with the variable. CI validate uses a throwaway SSH key for the same reason.
- The guard hook has expected false positives: heredocs or PR bodies that mention forbidden commands get blocked. Use the Write/Edit tools for such text.
- Infra unchanged: `proxmox-shared` and `test` applied; dev-01 not re-applied with the fixes.

**Next**
- Human: review and merge PR #21, set branch protection on main to require `CI OK`, and confirm `/recap` in a fresh session (Phase 0 DoD). Then write the Phase 0 ADR from `docs/adr/0000-template.md`.
- Then Phase 1: `aws-bootstrap` (S3 state, OIDC, plan-only role, Budgets).

## 2026-12-01 — Phase 0: agent foundation (part 1)
**Done**
- `wip/terraform-fixes` (local, not pushed): commits the uncommitted Terraform fixes as they were (import_from, gateway, image id, ipv4 validation, node_name removed, `verions.tf` → `versions.tf`, dev role tag).
- Tag `archive/v0-manual` on main @ `3d5846c` (local, not pushed).
- `phase0/foundation` (local, not pushed): removed `infra/proxmox/` from git and the empty `k8s/` dir. Added `CLAUDE.md` and `.claude/settings.json` (deny rules). Committed `docs/` (it was untracked before).

**State**
- `infra/proxmox/` still holds gitignored local files (old tfstate, tfvars, tfplan, `.terraform/`). The human should delete them (`rm -rf infra/proxmox`) once sure they aren't needed.
- Deny rules cover Claude's file tools and the listed Bash commands. Not yet enforced: `ansible-playbook --check` (set to ask for now) and secret reads via the shell (`cat x.tfvars`).
- Terraform open items unchanged (see the entry below). The WIP branch isn't merged yet.

**Next**
- Phase 0 part 2: PreToolUse/PostToolUse hooks (fmt+validate after `.tf` edits, block secret reads via the shell, enforce `--check`), `/recap` + `/infra-review` skills, fix `dependabot.yml`, CI lint jobs + `concurrency`, ADR template.

## 2026-12-01 — Plan adopted
**Done**
- Adopted docs/PLAN.md: agentic workflow, phases 0–7, decisions D1–D6.

**Current state of the repo**
- CI (`.github/workflows/ci.yml`): done. Path-filtered matrix, build-once with conditional push to GHCR, `ci-ok` gate, Node 24. `.github/dependabot.yml` exists but is EMPTY (broken).
- Terraform (`infra/terraform/`): new layout merged in PR #18 (`modules/proxmox-vm`, `envs/proxmox-shared|dev|test`). State is local (gitignored).
- **Uncommitted fixes on main's working tree** (commit these to a branch first): `import_from` + `gateway` wired in the module, image id corrected to `local:import/noble-20261017.qcow2`, `ipv4_cidr` validation, `node_name` removed from envs, `verions.tf` → `versions.tf`, dev role tag → `dev-env`.
- Applied: `proxmox-shared` (image noble-20261017) and `test` (3 VMs with OS). **`dev` not yet applied with the fixes** — dev-01 (VM 210) still has a blank disk.
- Still open in Terraform:
  - module still reads `file("~/.ssh/id_ed25519.pub")`; should use `trimspace(var.ssh_public_key)`
  - tags: use `env-<env>` + `role-<role>` scheme (test still has `devops`)
  - `outputs.tf` in dev and test (name → ip, vm_id) for Ansible
  - `infra/proxmox/` (old roots) still tracked in git; local old state files there can be deleted
- Ansible: old roles from the native-systemd dev setup; inventories with hand-typed IPs. To be reworked in Phase 2.
- Proxmox: token `terraform@pve!terraform` with custom role `TerraformProv` (has Datastore.Allocate). Old `root@pam!terraform` admin token removed.
- IPs: test-cp-01 .200 (VM 200), test-worker-01 .201, test-worker-02 .202, dev-01 .210. Gateway 192.168.1.1.

**Next**
- Phase 0: commit WIP Terraform to a branch; archive tag; CLAUDE.md + `.claude/` settings/hooks/skills; fix dependabot.yml; CI lint jobs.
