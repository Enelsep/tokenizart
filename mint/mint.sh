#!/usr/bin/env bash
# Mints the next 42 Materia token on Sepolia to the given keystore account (one token per wallet).
# Usage: ./mint/mint.sh [keystore account, default "deployer"] [extra forge options...]
# Requires SEPOLIA_RPC_URL in code/.env and a deployed contract (deployment/contract_address.txt).
# The keystore password is read from pass.txt at the repository root if it exists, otherwise forge asks for it.
set -euo pipefail

KEYSTORE_ACCOUNT="${1:-deployer}"
shift || true

cd "$(dirname "$0")/../code"
password_option=()
[[ -f ../pass.txt ]] && password_option=(--password-file ../pass.txt)

forge script ../mint/Mint.s.sol:MintMateria42 \
    --rpc-url sepolia \
    --account "$KEYSTORE_ACCOUNT" "${password_option[@]}" \
    --broadcast \
    "$@"
