# 42 Materia — Whitepaper

## 1. What 42 Materia is

42 Materia is a collection of **7 unique digital artworks** by **epesnel**, each issued as one non-fungible token (NFT) on Ethereum.

Every artwork shows the number **42** made of an unusual material (iridescent resin, banded agate, burnt slag, molten pewter, torn tissue…), photographed as a sculpture in a museum: on a plinth or a steel stand, sometimes next to its exhibit card. The collection is a small imaginary museum where every piece is the same number interpreted through a different material.

Owning a token means being the recorded owner of one of these artworks on the blockchain. Ownership is public and can be checked by anyone, and only the owner can transfer it.

## 2. The artworks

| Token | Name | Material | Display |
|---|---|---|---|
| 0 | 42 · Lichen Glass | Resin and mineral crust | Steel rod stand |
| 1 | 42 · Slag Blush | Paint and oxidized slag | White plinth |
| 2 | 42 · Nacre Veil | Pearlescent membrane | Disc base on plinth |
| 3 | 42 · Rose Agate | Banded agate | Rod with exhibit card |
| 4 | 42 · Faded Fresco | Chalk resin | Weathered concrete plinth |
| 5 | 42 · Liquid Pewter | Molten metal | White plinth with wall label |
| 6 | 42 · Holographic Rag | Tissue, felt and resin | Black steel stand |

Each image is 2048 × 2048 pixels (JPEG). The supply is fixed: there will never be more than these 7 tokens.

## 3. How the token works

### On-chain: the contract

The `Materia42` contract follows **ERC-721**, the Ethereum standard for NFTs. It records, for each token id, which address owns it. Its main operations are:

- **`mint()`**: anyone can call it to receive the next artwork. Tokens are created in order (0, 1, 2…), so token N always corresponds to image N. After the 7th, minting is closed.
- **`ownerOf(id)`**: returns the address that owns a token. This is how ownership is proved.
- **`tokenURI(id)`**: returns the IPFS link to the token's metadata, for example `ipfs://bafybeidsrm…/3.json`.
- **`transferFrom` / `safeTransferFrom`**: the owner (or an address they approved) moves the token to someone else.

The contract is deployed on **Sepolia**, Ethereum's public testnet, at `0xFeAC7e83A4E866ef807f1910a5e8D50B69267858`. Its source code is verified on Etherscan, so anyone can read it and compare it with this repository.

### Off-chain: IPFS

Storing a 1 MB image on Ethereum would be very expensive, so only a short link is stored on-chain. The images and their descriptions live on **IPFS**, a distributed storage network where each file is addressed by the hash of its content (its CID):

```
tokenURI(3)  →  ipfs://<metadata folder>/3.json  →  "image": ipfs://<images folder>/3.jpg
  (on-chain)          (IPFS, JSON)                          (IPFS, picture)
```

Because a CID is a content hash, changing one byte of an image or a metadata file would produce a different CID. The contract stores the metadata folder's CID once, at deployment, with no way to change it. The token therefore permanently points to these exact files.

The files are pinned on **Pinata**, which keeps them online. Any public IPFS gateway can serve them, for example `https://gateway.pinata.cloud/ipfs/<CID>/…` or `https://ipfs.io/ipfs/<CID>/…`.

### Metadata

Each token's JSON file follows the format read by wallets and marketplaces:

```json
{
  "name": "42 · Rose Agate",
  "description": "A slab of brushed rose agate with burnt mineral edges, catalogued by the small card at its feet. From 42 Materia: strange textured materials forming the number 42, displayed as museum art.",
  "image": "ipfs://bafybeiblyu3bd6rbzoy4gcdtwerrrei44vkmrihbjhvybrobkfejlpizl4/3.jpg",
  "artist": "epesnel",
  "attributes": [
    { "trait_type": "Artist", "value": "epesnel" },
    { "trait_type": "Collection", "value": "42 Materia" },
    { "trait_type": "Title", "value": "Rose Agate" },
    { "trait_type": "Material", "value": "Banded agate" },
    { "trait_type": "Palette", "value": "Rose, amber, sky blue" },
    { "trait_type": "Display", "value": "Rod with exhibit card" }
  ]
}
```

- `name` always contains **42** and the artwork's **title**.
- `artist` is the author's login, **epesnel**. It is repeated as an attribute so that marketplaces that only display attributes show it too. It is also readable on-chain through the contract's `ARTIST()` function.

## 4. Trust and security

The collection is designed so that nobody has to trust its creator after deployment:

- **No admin.** The contract has no owner or admin role. Nobody, including the deployer, can mint to another address, change the metadata, pause the contract or take a token back.
- **Fixed supply.** `MAX_SUPPLY` is a constant (7), and `mint()` refuses to go beyond it.
- **Fixed content.** The metadata link is set once and the files are content-addressed, so the artworks cannot be swapped.
- **Standard ownership.** Transfers, approvals and `ownerOf` come unchanged from OpenZeppelin's audited ERC-721 implementation.
- **Safe minting.** Tokens are delivered with `_safeMint`, which refuses contracts that cannot handle NFTs, so no token can be lost in such a contract. The contract updates its counter before delivering the token, so re-entering `mint()` cannot produce two tokens with the same id.
- **Tested.** 15 automated tests cover minting, the supply cap, metadata links, transfers, permissions, re-entrancy, plus fuzz tests with random wallets and amounts.

What the contract does **not** prevent: one person can mint several tokens, from one or several wallets. This is intentional for a testnet demo. Restricting it would require an allowlist or an admin, which goes against the no-admin design.

## 5. Using 42 Materia

- **Mint:** on the website, connect Phantom or MetaMask on Sepolia and click *Mint next artwork*. From a terminal, run `./mint/mint.sh`. Either way you need a little Sepolia ETH for gas, which is free from a faucet.
- **See your NFT:** on the website gallery, on Etherscan's token page, or in any wallet that supports Sepolia NFTs.
- **Prove ownership:** call `ownerOf(id)`, from Etherscan's *Read Contract* tab, with `cast call`, or by looking at the gallery caption.

Step-by-step commands are in the [usage guide](usage_guide.md), and the full contract interface is in the [contract reference](contract_reference.md).
