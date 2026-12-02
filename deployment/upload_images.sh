#!/usr/bin/env bash
# Uploads every NFT image in NFTs/ to IPFS through Pinata, as a single folder.
# "N_N.jpg" is renamed "N.jpg" inside the folder, so token N's image is ipfs://<CID>/N.jpg
# Requires PINATA_JWT in code/.env. The resulting folder CID is written to deployment/images_cid.txt
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
IMAGES_DIR="$REPO_ROOT/NFTs"
FOLDER_NAME="tokenizart-images"
CID_OUTPUT_FILE="$REPO_ROOT/deployment/images_cid.txt"

source "$REPO_ROOT/code/.env"
: "${PINATA_JWT:?PINATA_JWT is missing from code/.env}"

# One multipart "file" field per image; the filename carries the path inside the IPFS folder
form_fields=()
for image_path in "$IMAGES_DIR"/*_*.jpg; do
    token_id="$(basename "$image_path" | cut -d_ -f1)"
    form_fields+=(-F "file=@$image_path;filename=$FOLDER_NAME/$token_id.jpg")
done

# Folder uploads are only supported by the legacy pinning endpoint, not by /v3/files
response="$(curl -sS --fail-with-body -X POST "https://api.pinata.cloud/pinning/pinFileToIPFS" \
    -H "Authorization: Bearer $PINATA_JWT" \
    "${form_fields[@]}" \
    -F "pinataMetadata={\"name\":\"$FOLDER_NAME\"}" \
    -F 'pinataOptions={"cidVersion":1}')"

folder_cid="$(jq -r '.IpfsHash' <<<"$response")"
echo "$folder_cid" > "$CID_OUTPUT_FILE"

echo "Uploaded folder $FOLDER_NAME, CID: $folder_cid (saved to deployment/images_cid.txt)"
for image_path in "$IMAGES_DIR"/*_*.jpg; do
    token_id="$(basename "$image_path" | cut -d_ -f1)"
    echo "  token $token_id -> ipfs://$folder_cid/$token_id.jpg  (https://gateway.pinata.cloud/ipfs/$folder_cid/$token_id.jpg)"
done
