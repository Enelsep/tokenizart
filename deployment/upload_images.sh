#!/usr/bin/env bash
# Uploads every NFT image in NFTs/ to IPFS through Pinata, as a single folder.
# "N_N.jpg" is renamed "N.jpg" inside the folder, so token N's image is ipfs://<CID>/N.jpg
# Requires PINATA_JWT in code/.env. The resulting folder CID is written to deployment/images_cid.txt
set -euo pipefail
source "$(dirname "$0")/pinata.sh"

FOLDER_NAME="tokenizart-images"

files_to_upload=()
for image_path in "$REPO_ROOT"/NFTs/*_*.jpg; do
    token_id="$(basename "$image_path" | cut -d_ -f1)"
    files_to_upload+=("$image_path=$token_id.jpg")
done

folder_cid="$(pin_folder "$FOLDER_NAME" "${files_to_upload[@]}")"
echo "$folder_cid" > "$REPO_ROOT/deployment/images_cid.txt"

echo "Uploaded folder $FOLDER_NAME, CID: $folder_cid (saved to deployment/images_cid.txt)"
for entry in "${files_to_upload[@]}"; do
    file_name="${entry#*=}"
    echo "  ipfs://$folder_cid/$file_name  (https://gateway.pinata.cloud/ipfs/$folder_cid/$file_name)"
done
