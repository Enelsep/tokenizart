#!/usr/bin/env bash
# Uploads the token metadata in deployment/metadata/ to IPFS through Pinata, as a single folder.
# Token N's metadata is then ipfs://<CID>/N.json, so the contract's base URI is ipfs://<CID>/
# Requires PINATA_JWT in code/.env. The resulting folder CID is written to deployment/metadata_cid.txt
set -euo pipefail
source "$(dirname "$0")/pinata.sh"

FOLDER_NAME="tokenizart-metadata"

files_to_upload=()
for metadata_path in "$REPO_ROOT"/deployment/metadata/*.json; do
    files_to_upload+=("$metadata_path=$(basename "$metadata_path")")
done

folder_cid="$(pin_folder "$FOLDER_NAME" "${files_to_upload[@]}")"
echo "$folder_cid" > "$REPO_ROOT/deployment/metadata_cid.txt"

echo "Uploaded folder $FOLDER_NAME, CID: $folder_cid (saved to deployment/metadata_cid.txt)"
echo "Contract base URI: ipfs://$folder_cid/"
for entry in "${files_to_upload[@]}"; do
    file_name="${entry#*=}"
    echo "  ipfs://$folder_cid/$file_name  (https://gateway.pinata.cloud/ipfs/$folder_cid/$file_name)"
done
