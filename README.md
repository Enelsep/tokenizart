# 42 Materia — TokenizeArt

**42 Materia** is a collection of 7 NFTs by **epesnel**: strange textured materials (resin, agate, slag, pewter, torn tissue…) shaped into the number **42** and displayed as museum pieces.

It is an ERC-721 contract deployed on the Ethereum **Sepolia** testnet. The images and the metadata are stored on **IPFS**, and a small website lets anyone mint the next artwork and see who owns each one.

## Deployment

| | |
|---|---|
| Network | Ethereum **Sepolia** testnet (chain id `11155111`) |
| Contract | [`0xFeAC7e83A4E866ef807f1910a5e8D50B69267858`](https://sepolia.etherscan.io/address/0xFeAC7e83A4E866ef807f1910a5e8D50B69267858) (source code verified on Etherscan) |
| Deployment transaction | [`0x9339a1e8…bf360`](https://sepolia.etherscan.io/tx/0x9339a1e870631bc69e8b8324778a4396a64a311cfc68cb7ee2162d61cfdbf360) (block 12269560) |
| Deployer | `0x0A781cca2691b57a86b6d36eB83e366d36F15e84` |
| Token name / symbol | `42 Materia` / `MAT42` |
| Images on IPFS | `ipfs://bafybeiblyu3bd6rbzoy4gcdtwerrrei44vkmrihbjhvybrobkfejlpizl4/` |
| Metadata on IPFS | `ipfs://bafybeidsrm6h23z6db7jwijufiyxjag5ysj6xh6ax22jx3tys2hzouvmp4/` |

To check who owns a token (here token 0), with [Foundry](https://getfoundry.sh) installed:

```sh
cast call 0xFeAC7e83A4E866ef807f1910a5e8D50B69267858 "ownerOf(uint256)(address)" 0 --rpc-url https://ethereum-sepolia-rpc.publicnode.com
```

The same check can be done without any tool on [Etherscan](https://sepolia.etherscan.io/address/0xFeAC7e83A4E866ef807f1910a5e8D50B69267858#readContract) (*Contract → Read Contract → ownerOf*), or on the website.

## Repository structure

```
.
├── README.md             this file
├── NFTs/                 the 7 original images (N_N.jpg is token N)
├── code/                 Foundry project: the contract, its tests, the Foundry config
│   ├── src/Materia42.sol       the ERC-721 contract
│   ├── test/Materia42.t.sol    15 tests (unit, security, fuzz)
│   └── broadcast/              records of the transactions sent to Sepolia
├── deployment/           everything needed to deploy
│   ├── upload_images.sh        uploads NFTs/ to IPFS through Pinata
│   ├── upload_metadata.sh      uploads metadata/ to IPFS through Pinata
│   ├── metadata/               the 7 metadata JSON files (name, artist, image, attributes)
│   ├── Deploy.s.sol, deploy.sh deploys the contract to Sepolia and verifies it on Etherscan
│   └── *_cid.txt, contract_address.txt  results of each step, read by the next one
├── mint/                 Mint.s.sol, mint.sh: mints the next token from the command line
├── tokenizart_webapp/    the minting website (bonus), React + Vite + viem
└── documentation/        whitepaper, contract reference and usage guide
```

## Choices and reasons

**Blockchain: Ethereum, Sepolia testnet.** Ethereum is where the NFT standard (ERC-721) comes from, so it has the most tools, wallets and explorers supporting it. Sepolia is Ethereum's recommended public testnet: it behaves like mainnet, its ETH is free from faucets, and Etherscan, Phantom and MetaMask all support it. No real money is involved.

**Standard: ERC-721, through OpenZeppelin.** ERC-721 is the Ethereum standard for non-fungible tokens: each token has a unique id and a single owner (`ownerOf`). The contract inherits OpenZeppelin's implementation (v5.7) instead of rewriting it: it is the most audited and widely used one, so ownership, transfers and approvals behave exactly as wallets and marketplaces expect. The contract itself only adds what is specific to this collection, in about 30 lines.

**Language and tooling: Solidity with Foundry.** Solidity is the main language of the Ethereum Virtual Machine. Foundry was chosen over Hardhat or Remix because everything is written in Solidity, tests included, and because one toolchain covers it all: compiling and testing (`forge`), deploying through scripts (`forge script`), verifying on Etherscan, and reading the chain from the terminal (`cast`).

**Storage: IPFS, pinned with Pinata.** The subject requires distributed storage. On IPFS a file's address (its CID) is the hash of its content, so the images and metadata cannot be swapped without the link changing. Pinata keeps the files available. The 7 images are uploaded as one folder, and so are the 7 metadata files, so a token's link is simply `<folder>/<id>`.

**Metadata.** Each token has a JSON file following the format used by OpenSea and wallets: `name` (always "42 · " followed by the artwork's title), `description`, `image` (the IPFS link to the picture), `artist` (`epesnel`, the author's login) and `attributes` (Artist, Collection, Title, Material, Palette, Display). The artist is also readable on-chain through `ARTIST()`.

**Minting: public, in order, capped at 7.** Anyone can call `mint()`, which gives the caller the next artwork: token 0, then 1, and so on, so token N is always image N. There is no limit per wallet, which keeps the demo simple on a testnet. Once the 7 artworks are minted, `mint()` reverts with `MaxSupplyReached`.

**Security: no admin.** The contract has no owner or admin role. Nobody, not even the deployer, can change the metadata link, mint to someone else's address or move a token they do not own. Only a token's holder (or an address they approve) can transfer it. The metadata location is set once at deployment and has no setter. `mint()` updates its counter before handing the token over, so a contract re-entering `mint()` simply gets the next id (this is tested). The deployer's private key is kept in Foundry's encrypted keystore, never in a file.

**Website (bonus): React, Vite and viem.** The page reads the contract directly from Sepolia, so the gallery works without a wallet. Visitors connect Phantom or MetaMask to mint. It uses viem, a small TypeScript library for Ethereum, instead of heavier wallet frameworks.

## Quick start

Full instructions are in [documentation/usage_guide.md](documentation/usage_guide.md). In short:

```sh
git clone --recurse-submodules <this repository> && cd tokenizart
cd code && forge test                  # run the 15 tests
cd .. && ./mint/mint.sh <account>      # mint the next token (needs code/.env and a Foundry keystore)
cd tokenizart_webapp && npm install && npm run dev   # open the minting website
```

## Documentation

- [Whitepaper](documentation/whitepaper.md): what 42 Materia is, the artworks, how the token works
- [Contract reference](documentation/contract_reference.md): every function, error and event, and the security model
- [Usage guide](documentation/usage_guide.md): set-up, tests, IPFS upload, deployment, minting, checking ownership, and a demo walkthrough for the evaluation
