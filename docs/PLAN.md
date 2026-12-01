# Platform Plan — monorepo-devops-practice

## Goal
A production-like hybrid platform for one app (frontend + Node API + MySQL) with three environments, built entirely from this repo. Agents do most of the implementation; the human decides, reviews and applies.

## Target architecture

| | Dev | Test | Prod |
|---|---|---|---|
| Where | 1 VM on Proxmox | 3-node k3s on Proxmox | EKS on AWS, **ephemeral** |
| Provisioning | Terraform | Terraform | Terraform |
| Config | Ansible | Ansible (k3s install) | — (managed) |
| App runtime | Docker Compose, same GHCR images | Helm via ArgoCD | Helm via ArgoCD |
| Database | MySQL container | MySQL StatefulSet | RDS MySQL |
| Ingress | Traefik/Nginx on VM | Traefik + cert-manager | AWS LB + cert-manager |
| Lifetime | Always on | Always on | On demand, auto-destroyed after TTL |

**Principles**
- One artifact everywhere: images built once in CI, deployed by **digest**. Promotion = changing a digest, never rebuilding.
- Everything as code. UI clicking is for debugging only.
- All Terraform state in S3 (native locking), including Proxmox roots.
- No long-lived cloud keys: GitHub Actions authenticates to AWS via OIDC.
- Prod costs ~$0 when down: no NAT Gateway, TTL auto-destroy, Budgets alert.

## Repo layout (target)

```
apps/                 frontend, api-gateway
db/migrations/        SQL migrations
infra/
  terraform/
    modules/          proxmox-vm, aws-network, aws-eks, aws-rds
    envs/             aws-bootstrap, proxmox-shared, dev, test, prod
  ansible/
    inventories/      dynamic (Proxmox plugin, grouped by tags)
    roles/  playbooks/
deploy/
  charts/app/         Helm chart
  values/             test.yaml, prod.yaml
  argocd/             app-of-apps per cluster
.github/workflows/    ci, deploy, prod-up, prod-down, prod-ttl
docs/                 PLAN.md, STATUS.md, adr/, runbooks/
CLAUDE.md             agent onboarding: conventions, rules, commands
.claude/              settings (permissions, hooks), skills
```

## How we build — the agent workflow

**Roles.** Agent: writes code, tests, CI, docs drafts. Human: decides (ADRs), reviews plans and diffs, runs `apply`, breaks things on purpose.

**Loop per task**
1. **Spec** — human writes goal + acceptance test (5–10 lines).
2. **Plan** — agent proposes the approach; human approves or corrects *before any code*.
3. **Build** — agent works on a branch; runs fmt / validate / tflint / linters / plan.
4. **PR** — diff + plan output in the description; human reviews.
5. **Apply** — human runs it. Agents never apply.
6. **Verify** — agent runs the acceptance test (ssh, curl, second plan = no changes).
7. **Log** — agent appends to `docs/STATUS.md`: done, next.

**Guardrails**
- `.claude/settings.json` denies: `terraform apply/destroy`, `kubectl delete`, `ansible-playbook` without `--check`, reading `*.tfvars`, `.env`, vault files.
- Hook: `terraform fmt` + `validate` after any `.tf` edit.
- Skills: `/infra-review` (review checklist), `/recap` (read STATUS.md + git, say where we stopped).
- CI gates: tflint, checkov, ansible-lint, kubeconform, trivy, `ci-ok` aggregate.
- Agent never holds Proxmox or AWS credentials; prod is applied only by the pipeline.

**Breaks are expected.** Every session ends with a STATUS.md entry ("next: X"). Every session after a break starts with `/recap`.

## Phases
Each phase ends with a **Definition of Done** verified by the human and one human-written ADR.

### Phase 0 — Foundation
- Tag current main as `archive/v0-manual`. Remove dead code: `infra/proxmox/` (old Terraform), `k8s/`. Keep `infra/terraform/` (reused in Phase 1) and `infra/ansible/` (reworked in Phase 2).
- CLAUDE.md, `.claude/` settings, hooks, skills.
- docs skeleton: STATUS.md, ADR template.
- CI: lint jobs; Dependabot (actions, npm, docker); workflow `concurrency`.
- **DoD:** `/recap` works in a fresh agent session; CI green on a PR.

### Phase 1 — State and VMs
- `aws-bootstrap` (local state, run once): S3 state bucket, GitHub OIDC provider, plan-only IAM role, Budgets alert.
- Migrate Proxmox roots to the S3 backend.
- Least-privilege Proxmox role/token (code or runbook).
- Finish the existing `proxmox-vm` module + `proxmox-shared`, `dev`, `test` roots (see STATUS.md for open fixes).
- **DoD:** plan = no changes in every root; all 4 VMs: SSH ok, internet ok.

### Phase 2 — Configuration
- Dynamic inventory by tags; base role (wait for cloud-init, SSH hardening).
- Dev: Docker + Compose pulling GHCR images.
- Test: k3s server + agents; kubeconfig fetched locally.
- Reuse existing roles where they fit.
- **DoD:** app reachable on dev; `kubectl get nodes` → 3 Ready; second Ansible run → `changed=0`.

### Phase 3 — Test environment (GitOps)
- Helm chart (probes, resources, migrations Job as hook).
- MySQL StatefulSet; secrets via SOPS + age.
- ArgoCD app-of-apps; Traefik ingress + cert-manager TLS.
- **DoD:** `git push` to `deploy/` → live on test without kubectl; killing a pod self-heals.

### Phase 4 — Delivery pipeline
- CI push → bot commit updates the image digest in `values/test.yaml`.
- Promotion to prod = PR copying the tested digest to `values/prod.yaml`.
- Post-deploy smoke test against test.
- **DoD:** merged app change reaches test automatically; prod digest == tested digest.

### Phase 5 — Prod on AWS (ephemeral)
- `aws-network` (public subnets, no NAT), `aws-eks`, `aws-rds`.
- `prod-up` / `prod-down` workflows (workflow_dispatch, OIDC); `prod-ttl` schedule destroys anything older than N hours.
- ArgoCD bootstrapped on the new cluster.
- **DoD:** `prod-up` → working app in ≲25 min; `prod-down` leaves **zero tagged resources** (verified by query); cost per session known.

### Phase 6 — Observability
- kube-prometheus-stack + Loki on test; app dashboards.
- One SLO (e.g. 99% availability / 7d) with an alert to Telegram or email.
- **DoD:** a deliberately broken API fires the alert within N minutes.

### Phase 7 — Operations
- MySQL backups to S3 + **restore drill**.
- NetworkPolicies, resource limits, Pod Security Standards.
- Chaos drills with runbooks: kill a node, fill a disk, expire a cert, corrupt a secret.
- **DoD:** restore works; each drill has a runbook someone else could follow.

## Decisions (accepted 2026-12-01; record each as an ADR when its phase starts)

| # | Decision | Choice |
|---|---|---|
| D1 | Dev runtime | Containers (Docker Compose), same artifact as test/prod |
| D2 | Domain | Buy a cheap domain for real TLS and prod ingress |
| D3 | Prod database | RDS MySQL |
| D4 | Secrets | SOPS + age everywhere |
| D5 | EKS module | `terraform-aws-modules/eks` |
| D6 | CI access to Proxmox | Proxmox applies run locally; self-hosted runner later |

## Must be explainable without an agent
Interview-critical. ADRs and chaos drills are how this gets learned:
- reading a `terraform plan`, incl. what `forces replacement` means
- Kubernetes Services, Ingress, probes — why they behave as they do
- an IAM policy, line by line
- where every dollar of prod cost comes from
- debugging CrashLoopBackOff and Pending pods
