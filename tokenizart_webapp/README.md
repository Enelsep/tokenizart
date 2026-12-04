# 42Materia Museum — minting website

A single page that shows the 7 artworks of the 42 Materia collection and lets a visitor mint the next one.

- Reads the contract on Sepolia directly (`nextTokenId`, `MAX_SUPPLY`, `ownerOf`, `tokenURI`), so the gallery works without a wallet.
- Connects Phantom (EVM) or any wallet that provides `window.ethereum`, switches it to Sepolia, and calls `mint()`.
- Loads the metadata and images from IPFS through the Pinata gateway.

Built with React, Vite and [viem](https://viem.sh).

```sh
npm install
npm run dev       # development server
npm run build     # production build in dist/
```

| File | Role |
|---|---|
| `src/config.ts` | contract address, metadata CID, the part of the ABI the site uses |
| `src/chain.ts` | Sepolia connection, loading the collection state and metadata |
| `src/App.tsx` | wallet connection, minting, gallery |
| `src/index.css` | styles |

Optional: `VITE_SEPOLIA_RPC_URL` in a `.env` file to read the chain through your own RPC instead of the public default.

See [the usage guide](../documentation/usage_guide.md) for the full walkthrough.
