#!/usr/bin/env bash
# Mints the next 42 Materia token on Sepolia to the given keystore account.
# Usage: ./mint/mint.sh [keystore account, default "deployer"] [extra forge options...]
# Requires SEPOLIA_RPC_URL in code/.env and a deployed contract (deployment/contract_address.txt).
# Forge asks for the keystore password.
set -euo pipefail

KEYSTORE_ACCOUNT="${1:-deployer}"
shift || true

cd "$(dirname "$0")/../code"

forge script ../mint/Mint.s.sol:MintMateria42 \
    --rpc-url sepolia \
    --account "$KEYSTORE_ACCOUNT" \
    --broadcast \
    "$@"
