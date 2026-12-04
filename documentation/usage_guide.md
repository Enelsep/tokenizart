# 42 Materia — Usage guide

This guide covers everything needed to use 42 Materia, from a fresh clone to minting and proving ownership. If you only want to check the deployed collection, jump to [7. Check ownership and display an NFT](#7-check-ownership-and-display-an-nft): it needs no set-up.

## 1. Prerequisites

| Tool | Used for | Install |
|---|---|---|
| [Foundry](https://getfoundry.sh) (`forge`, `cast`) | tests, deployment, minting, reading the chain | `curl -L https://foundry.paradigm.xyz \| bash && foundryup` |
| Node.js 20+ and npm | the website | <https://nodejs.org> |
| `curl`, `jq` | IPFS upload scripts | system packages |
| A wallet with Sepolia ETH | paying gas | Phantom or MetaMask; free ETH from a Sepolia faucet (e.g. Google Cloud's or Alchemy's) |

Accounts, only needed to deploy or upload again:

- a **Sepolia RPC URL** (Alchemy, Infura, or a public one such as `https://ethereum-sepolia-rpc.publicnode.com`)
- an **Etherscan API key**, to verify the source code
- a **Pinata JWT** (app.pinata.cloud → API Keys), to upload to IPFS

## 2. Set-up

```sh
git clone --recurse-submodules <repository url> tokenizart
cd tokenizart
# already cloned without submodules? run: git submodule update --init --recursive

cp code/.env.example code/.env     # then fill in the values
```

`code/.env` (never committed):

```sh
SEPOLIA_RPC_URL=https://...
ETHERSCAN_API_KEY=...
PINATA_JWT=...
```

**Wallet.** The scripts sign with a Foundry **encrypted keystore**, so the private key is never stored in plain text. Export the private key of your wallet (in Phantom: account settings → *Show Private Key*, then choose the Ethereum key), then:

```sh
cast wallet import deployer --interactive   # paste the key, choose a password
cast wallet address --account deployer      # check: prints your address
```

`deployer` is the account name the scripts use by default. Any other name can be passed as their first argument.

## 3. Run the tests

```sh
cd code
forge build
forge test            # 15 tests
forge test -vvv       # with details on failures
```

## 4. Upload the artworks to IPFS

*Already done for the deployed collection. Only needed to publish new images or metadata.*

```sh
./deployment/upload_images.sh      # NFTs/N_N.jpg → ipfs://<images CID>/N.jpg,     CID saved in deployment/images_cid.txt
# edit deployment/metadata/N.json so that "image" uses the new images CID
./deployment/upload_metadata.sh    # deployment/metadata/  → ipfs://<metadata CID>/N.json, CID saved in deployment/metadata_cid.txt
```

Each script prints a gateway link for every file, so you can check them in a browser.

## 5. Deploy the contract

```sh
./deployment/deploy.sh             # or: ./deployment/deploy.sh <keystore account>
```

The script:

1. reads `deployment/metadata_cid.txt` and builds the base URI `ipfs://<CID>/`,
2. deploys `Materia42` to Sepolia, signing with your keystore (Forge asks for its password),
3. verifies the source code on Etherscan,
4. writes the new address to `deployment/contract_address.txt`, which the mint script reads.

The transaction details are saved in `code/broadcast/Deploy.s.sol/11155111/`.

If you redeploy, also update `CONTRACT_ADDRESS` in `tokenizart_webapp/src/config.ts` so the website uses the new contract.

## 6. Mint

**From the terminal:**

```sh
./mint/mint.sh                     # or: ./mint/mint.sh <keystore account>
```

It mints the next token to the account's address and prints the token id, its owner (`ownerOf`) and its `tokenURI`. Each run mints one more token, up to 7.

**From the website:**

```sh
cd tokenizart_webapp
npm install
npm run dev                        # open the printed URL, e.g. http://localhost:5173
```

1. Click **Connect wallet** and approve in Phantom or MetaMask. In Phantom, first enable *Settings → Developer Settings → Testnet Mode*.
2. Click **Mint next artwork**. The site switches the wallet to Sepolia and asks you to confirm the transaction.
3. Once the block is mined, the artwork lights up in the gallery with "Yours", and a link to the transaction is shown.

Click your address at the top right to **disconnect**.

The website reads the chain through a public Sepolia RPC by default. To use your own, create `tokenizart_webapp/.env` with `VITE_SEPOLIA_RPC_URL=https://...`.

## 7. Check ownership and display an NFT

These commands only read the chain: no wallet and no gas needed. Run them from `code/` to use the RPC in `code/.env`, or replace `sepolia` with `https://ethereum-sepolia-rpc.publicnode.com`.

```sh
cd code
CONTRACT=0xFeAC7e83A4E866ef807f1910a5e8D50B69267858

cast call $CONTRACT "nextTokenId()(uint256)" --rpc-url sepolia               # number of tokens minted
cast call $CONTRACT "ownerOf(uint256)(address)" 0 --rpc-url sepolia          # owner of token 0
cast call $CONTRACT "balanceOf(address)(uint256)" <address> --rpc-url sepolia # tokens held by an address
cast call $CONTRACT "tokenURI(uint256)(string)" 0 --rpc-url sepolia          # ipfs://…/0.json
cast call $CONTRACT "ARTIST()(string)" --rpc-url sepolia                      # "epesnel"
```

**Display the NFT:** turn the `ipfs://` link into a gateway link, then open the `image` it contains:

```sh
curl -s https://gateway.pinata.cloud/ipfs/bafybeidsrm6h23z6db7jwijufiyxjag5ysj6xh6ax22jx3tys2hzouvmp4/0.json | jq
# then open the "image" value, with ipfs:// replaced by https://gateway.pinata.cloud/ipfs/
```

Without a terminal:

- **Website:** each minted artwork shows its owner, linked to Etherscan.
- **Etherscan:** [contract page](https://sepolia.etherscan.io/address/0xFeAC7e83A4E866ef807f1910a5e8D50B69267858#readContract) → *Read Contract* → `ownerOf` / `tokenURI`. Each token also has its own page at `https://sepolia.etherscan.io/nft/0xFeAC7e83A4E866ef807f1910a5e8D50B69267858/<id>`.

## 8. Transfer a token

Only the token's owner, or an address they approved, can move it:

```sh
cd code
cast send $CONTRACT "transferFrom(address,address,uint256)" <your address> <recipient> <id> \
    --account deployer --rpc-url sepolia
cast call $CONTRACT "ownerOf(uint256)(address)" <id> --rpc-url sepolia   # now the recipient
```

Sending the same command from an account that does not own the token fails with `ERC721InsufficientApproval`.

## 9. Demo for the evaluation

A short walkthrough that shows every requirement, in about 5 minutes:

| Step | Command / action | What it shows |
|---|---|---|
| 1 | Open the README: network and address | Deployed on a public testnet |
| 2 | Open `NFTs/` or the website | The images all contain **42** |
| 3 | `curl` one metadata file (section 7) | Stored on IPFS; `name` contains 42 and a title; `artist` is `epesnel` |
| 4 | Read `code/src/Materia42.sol` | ERC-721 standard (OpenZeppelin), commented code, no admin |
| 5 | `cd code && forge test` | 15 passing tests, including security cases |
| 6 | Etherscan contract page → *Code* tab | Verified source, identical to the repository |
| 7 | `./mint/mint.sh`, or **Mint** on the website | Minting works; the new owner is printed or displayed |
| 8 | `cast call … ownerOf` on the new id | Ownership can be confirmed |
| 9 | `cast send … transferFrom` from a wallet that is not the owner | Only the owner can move a token |
| 10 | Website gallery | The NFT is displayed, with its owner |

The collection has 7 tokens. If they are all minted, `mint()` reverts with `MaxSupplyReached`, which is itself a good demonstration. To mint again, deploy a fresh contract (section 5).

## 10. Troubleshooting

| Problem | Cause and fix |
|---|---|
| `Failed to decrypt keystore … Mac Mismatch` | Wrong keystore password. Check it with `cast wallet address --account deployer`. |
| `insufficient funds for gas` | The wallet has no Sepolia ETH: use a faucet. |
| `MaxSupplyReached` | All 7 tokens are minted. |
| `ERC721NonexistentToken` | That token id has not been minted yet (see `nextTokenId`). |
| The website does not switch to Sepolia in Phantom | Enable *Testnet Mode* in Phantom's developer settings. |
| Images load slowly | The first load from an IPFS gateway can take a few seconds. |
