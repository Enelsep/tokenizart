# Materia42 — Contract reference

Source: [code/src/Materia42.sol](../code/src/Materia42.sol), Solidity 0.8.30, OpenZeppelin Contracts v5.7.

Deployed on Sepolia at [`0xFeAC7e83A4E866ef807f1910a5e8D50B69267858`](https://sepolia.etherscan.io/address/0xFeAC7e83A4E866ef807f1910a5e8D50B69267858#code) (verified).

```
Materia42  is  ERC721 (OpenZeppelin)
```

## Constructor

```solidity
constructor(string memory metadataBaseURI)
```

Sets the token name to `42 Materia` and the symbol to `MAT42`, and stores `metadataBaseURI`: the IPFS folder holding the metadata, ending with a slash. The deploy script builds it from `deployment/metadata_cid.txt`:

```
ipfs://bafybeidsrm6h23z6db7jwijufiyxjag5ysj6xh6ax22jx3tys2hzouvmp4/
```

There is no function to change it afterwards.

## Collection-specific functions

These are the functions `Materia42` adds to the ERC-721 standard.

| Function | Type | Description |
|---|---|---|
| `mint() returns (uint256 tokenId)` | write, anyone | Mints the next token (`nextTokenId`) to the caller and returns its id. Reverts with `MaxSupplyReached` once 7 tokens exist, and with `ERC721InvalidReceiver` if the caller is a contract that cannot receive NFTs. |
| `tokenURI(uint256 tokenId) returns (string)` | view | `<baseURI><tokenId>.json`, e.g. `ipfs://bafybeidsrm…/3.json`. Reverts with `ERC721NonexistentToken` for a token that has not been minted. |
| `nextTokenId() returns (uint256)` | view | Id of the next token to be minted, which is also the number of tokens minted so far. |
| `MAX_SUPPLY() returns (uint256)` | constant | `7`, the number of artworks. |
| `ARTIST() returns (string)` | constant | `"epesnel"`, the artist's login. |

## Inherited ERC-721 functions

These come unchanged from OpenZeppelin's ERC-721 implementation.

| Function | Description |
|---|---|
| `ownerOf(uint256 tokenId) returns (address)` | Owner of a token. Reverts with `ERC721NonexistentToken` if it does not exist. |
| `balanceOf(address owner) returns (uint256)` | Number of tokens held by an address. |
| `name()` / `symbol()` | `"42 Materia"` / `"MAT42"`. |
| `transferFrom(address from, address to, uint256 tokenId)` | Moves a token. The caller must be its owner, approved for it, or an approved operator. |
| `safeTransferFrom(from, to, tokenId[, data])` | Same, but refuses to send to a contract that cannot receive NFTs. |
| `approve(address to, uint256 tokenId)` | Lets `to` transfer this one token. Only the owner or an operator can call it. |
| `setApprovalForAll(address operator, bool approved)` | Lets `operator` transfer all of the caller's tokens (used by marketplaces). |
| `getApproved(uint256 tokenId)` / `isApprovedForAll(owner, operator)` | Read the approvals. |
| `supportsInterface(bytes4 interfaceId)` | ERC-165: returns true for ERC-721 and ERC-721 Metadata. |

## Events

| Event | When |
|---|---|
| `Transfer(address indexed from, address indexed to, uint256 indexed tokenId)` | On every mint (`from` = `0x0`) and transfer. Explorers and wallets use it to track ownership. |
| `Approval(owner, approved, tokenId)` | When `approve` is called. |
| `ApprovalForAll(owner, operator, approved)` | When `setApprovalForAll` is called. |

## Errors

| Error | Cause |
|---|---|
| `MaxSupplyReached()` | `mint()` called after the 7 tokens have been minted. |
| `ERC721NonexistentToken(uint256 tokenId)` | `ownerOf` or `tokenURI` called on a token that has not been minted. |
| `ERC721InsufficientApproval(address operator, uint256 tokenId)` | Transfer attempted by an address that neither owns nor is approved for the token. |
| `ERC721InvalidReceiver(address receiver)` | Mint or safe transfer to a contract without `onERC721Received`. |

## State

| Variable | Visibility | Meaning |
|---|---|---|
| `nextTokenId` | public | Next id to mint, incremented by `mint()`. |
| `_metadataBaseURI` | private | IPFS folder of the metadata, set once in the constructor. |
| owners, balances, approvals | private, in ERC-721 | Ownership records, read through the functions above. |

## Security model

**Roles.** There is no privileged role: no `owner`, no admin and no function restricted to the deployer. Every address has the same rights:

| Action | Who can do it |
|---|---|
| Mint the next token | Anyone, until 7 tokens exist (for themselves only) |
| Transfer a token | Its owner, or an address the owner approved |
| Approve someone for a token | Its owner, or an operator the owner approved for all their tokens |
| Change the metadata, the supply or the artist | Nobody |
| Mint to another address, burn or seize a token | Nobody |

**Checks-effects-interactions.** `_safeMint` calls `onERC721Received` on the recipient when it is a contract, which hands control to outside code. `mint()` increments `nextTokenId` before that call, so if the recipient calls `mint()` again it gets the next id, never the same one. The test `test_Mint_ReentrancyGetsNextIdWithoutOverwriting` proves it.

**Overflow.** Solidity 0.8 reverts on arithmetic overflow, and `nextTokenId` never goes above 7 anyway.

**Immutability.** The contract is not upgradeable: no proxy and no `selfdestruct`. The code verified on Etherscan is the code that runs, permanently.

## Tests

[code/test/Materia42.t.sol](../code/test/Materia42.t.sol), run with `cd code && forge test`:

| Area | Tests |
|---|---|
| Deployment | name, symbol, artist, supply, counter; ERC-721 and ERC-721 Metadata interfaces |
| Minting | anyone mints in order; a wallet can mint several; `Transfer` event emitted; reverts after 7; reverts for a contract that cannot receive; re-entrancy gets the next id |
| Metadata | `tokenURI` format; `tokenURI` and `ownerOf` revert for unminted tokens |
| Transfers | holder can transfer; non-holder cannot; approved address can |
| Fuzz | random wallets mint random amounts (1 to 7), with ids and owners always consistent |
