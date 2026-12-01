# Status log

**Rule: every session ends with an entry here, even if nothing was finished.** Newest on top. Format: `## YYYY-MM-DD — title`, then **Done** / **State** / **Next** (see CLAUDE.md § Session log rule).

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
