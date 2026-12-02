#!/usr/bin/env bash
# Deploys Materia42 to Sepolia and verifies its source code on Etherscan.
# Usage: ./deployment/deploy.sh [keystore account, default "deployer"] [extra forge options...]
# Requires SEPOLIA_RPC_URL and ETHERSCAN_API_KEY in code/.env (loaded automatically by forge).
# The keystore password is read from pass.txt at the repository root if it exists, otherwise forge asks for it.
set -euo pipefail

KEYSTORE_ACCOUNT="${1:-deployer}"
shift || true

cd "$(dirname "$0")/../code"
password_option=()
[[ -f ../pass.txt ]] && password_option=(--password-file ../pass.txt)

forge script ../deployment/Deploy.s.sol:DeployMateria42 \
    --rpc-url sepolia \
    --account "$KEYSTORE_ACCOUNT" "${password_option[@]}" \
    --broadcast \
    --verify \
    "$@"
