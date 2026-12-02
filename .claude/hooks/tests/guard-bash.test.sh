#!/usr/bin/env bash
# Table test for guard-bash.sh. Usage: bash .claude/hooks/tests/guard-bash.test.sh
set -uo pipefail

guard="$(cd "$(dirname "$0")/.." && pwd)/guard-bash.sh"
fail=0
n=0

check() {
  local want=$1 cmd=$2 rc
  n=$((n + 1))
  jq -n --arg c "$cmd" '{tool_name:"Bash",tool_input:{command:$c}}' | bash "$guard" >/dev/null 2>&1
  rc=$?
  if [[ "$want" == block && $rc -ne 2 ]] || [[ "$want" == allow && $rc -ne 0 ]]; then
    echo "FAIL: expected $want (got rc=$rc): $cmd"
    fail=$((fail + 1))
  fi
}

# --- must block ---
check block 'terraform apply'
check block 'terraform apply -auto-approve'
check block 'terraform -chdir=infra/terraform/envs/test apply'
check block 'cd infra/terraform/envs/dev && terraform apply tfplan'
check block 'terraform destroy -target=module.node'
check block 'terraform -chdir=x destroy'
check block 'terraform import module.node.x 100'
check block 'terraform taint foo'
check block 'terraform force-unlock 123'
check block 'terraform state rm module.node'
check block 'terraform -chdir=x state mv a b'
check block 'terraform state push s.json'
check block 'terraform state pull'
check block 'terraform state show module.node'
check block 'terraform show'
check block 'terraform -chdir=x show plan.out'
check block 'echo "var.x" | terraform console'
check block 'terraform output -json'
check block 'terraform -chdir=x output -raw token'
check block 'cat infra/terraform/envs/dev/terraform.tfvars'
check block 'grep token -r . --include=*.tfvars'
check block 'terraform plan -var-file=prod.tfvars'
check block 'jq . terraform.tfstate'
check block 'cat terraform.tfstate.backup'
check block 'cat .env'
check block 'source apps/api-gateway/.env.local'
check block 'cat infra/ansible/inventories/dev/group_vars/all/vault.yml'
check block 'ansible-vault view x.yml'
check block 'kubectl delete pod x'
check block 'kubectl -n app delete deploy api'
check block 'ansible-playbook playbooks/dev.yml'
check block 'ansible-playbook -i inv playbooks/test-k3s-server.yml --diff'

# --- must allow ---
check allow 'terraform version'
check allow 'terraform -chdir=infra/terraform/envs/test plan'
check allow 'terraform -chdir=x init -backend=false'
check allow 'terraform -chdir=x validate'
check allow 'terraform fmt -check -recursive infra/terraform'
check allow 'terraform output'
check allow 'terraform state list'
check allow 'git status --short'
check allow 'cp .env.example .env.example.bak'
check allow 'ls apps/frontend'
check allow 'npm run environment-check'
check allow 'kubectl get pods -A'
check allow 'kubectl describe pod deleter'
check allow 'ansible-playbook --check -i inv playbooks/dev.yml'
check allow 'ansible-playbook -C playbooks/dev.yml'
check allow 'echo apply the plan later'

if ((fail)); then
  echo "$fail/$n guard tests failed"
  exit 1
fi
echo "all $n guard tests passed"
