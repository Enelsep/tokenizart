#!/usr/bin/env bash
# Deploys Materia42 to Sepolia and verifies its source code on Etherscan.
# Usage: ./deployment/deploy.sh [keystore account, default "deployer"] [extra forge options...]
# Requires SEPOLIA_RPC_URL and ETHERSCAN_API_KEY in code/.env (loaded automatically by forge).
# Forge asks for the keystore password.
set -euo pipefail

KEYSTORE_ACCOUNT="${1:-deployer}"
shift || true

cd "$(dirname "$0")/../code"

forge script ../deployment/Deploy.s.sol:DeployMateria42 \
    --rpc-url sepolia \
    --account "$KEYSTORE_ACCOUNT" \
    --broadcast \
    --verify \
    "$@"
