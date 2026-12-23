#!/usr/bin/env bash
# One-time Vault setup: init (1 key, learning setup), unseal, KV v2 at secret/, AppRole for config-server + iam-service.
# Saves keys to deploy-a07/vault-init.json  (KEEP PRIVATE, never commit).  Re-run later with:  bash scripts/vault-bootstrap.sh unseal
set -euo pipefail
cd "$(dirname "$0")/.."
V="docker exec -e VAULT_ADDR=https://127.0.0.1:8200 -e VAULT_CACERT=/vault/userconfig/tls/ca.crt"
if [ "${1:-}" = "unseal" ]; then
  $V vault vault operator unseal "$(jq -r '.unseal_keys_b64[0]' vault-init.json)"; exit 0; fi
if $V vault vault status -format=json 2>/dev/null | jq -e '.initialized==true' >/dev/null; then echo "already initialized"; else
  $V vault vault operator init -key-shares=1 -key-threshold=1 -format=json > vault-init.json; chmod 600 vault-init.json; fi
$V vault vault operator unseal "$(jq -r '.unseal_keys_b64[0]' vault-init.json)" >/dev/null || true
T="$(jq -r '.root_token' vault-init.json)"; VT="$V -e VAULT_TOKEN=$T vault vault"
$VT secrets enable -path=secret kv-v2 2>/dev/null || echo "kv already enabled"
$VT auth enable approle 2>/dev/null || echo "approle already enabled"
for r in config-server iam-service; do
  printf 'path "secret/data/*" { capabilities = ["read","list"] }\npath "secret/metadata/*" { capabilities = ["read","list"] }\n' | $V -i -e VAULT_TOKEN=$T vault vault policy write $r - 
  $VT write auth/approle/role/$r token_policies=$r token_ttl=1h token_max_ttl=4h
done
# placeholder secret so iam-service's vault:// import finds the path (real keys: see DEPLOY-A07.md)
$VT kv put secret/iam-service bootstrap=true >/dev/null
rid(){ $VT read -field=role_id auth/approle/role/$1/role-id; }
sid(){ $VT write -f -field=secret_id auth/approle/role/$1/secret-id; }
echo; echo "Put these in deploy-a07/.env :"
echo "CFG_VAULT_ROLE_ID=$(rid config-server)"; echo "CFG_VAULT_SECRET_ID=$(sid config-server)"
echo "IAM_VAULT_ROLE_ID=$(rid iam-service)";   echo "IAM_VAULT_SECRET_ID=$(sid iam-service)"
