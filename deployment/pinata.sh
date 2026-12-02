#!/usr/bin/env bash
# Shared Pinata helper, sourced by the upload_*.sh scripts. Loads PINATA_JWT from code/.env.

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$REPO_ROOT/code/.env"
: "${PINATA_JWT:?PINATA_JWT is missing from code/.env}"

# pin_folder FOLDER_NAME LOCAL_PATH=NAME_IN_FOLDER...
# Uploads the files as a single IPFS folder and prints the folder CID.
# Folder uploads are only supported by the legacy pinning endpoint, not by /v3/files.
pin_folder() {
    local folder_name="$1"
    shift
    # One multipart "file" field per file; the filename carries the path inside the IPFS folder
    local form_fields=()
    local entry
    for entry in "$@"; do
        form_fields+=(-F "file=@${entry%%=*};filename=$folder_name/${entry#*=}")
    done

    curl -sS --fail-with-body -X POST "https://api.pinata.cloud/pinning/pinFileToIPFS" \
        -H "Authorization: Bearer $PINATA_JWT" \
        "${form_fields[@]}" \
        -F "pinataMetadata={\"name\":\"$folder_name\"}" \
        -F 'pinataOptions={"cidVersion":1}' \
        | jq -r '.IpfsHash'
}
