import { createPublicClient, createWalletClient, custom, http, type Address, type EIP1193Provider } from 'viem'
import { sepolia } from 'viem/chains'
import { CONTRACT_ADDRESS, MATERIA42_ABI, METADATA_BASE_URI, ipfsToHttp } from './config'

declare global {
  interface Window {
    ethereum?: EIP1193Provider
    phantom?: { ethereum?: EIP1193Provider }
  }
}

export type Artwork = {
  tokenId: number
  name: string
  image: string
  /** Undefined while the token has not been minted */
  owner?: Address
}

// Read-only connection to Sepolia, works without a wallet (VITE_SEPOLIA_RPC_URL is optional)
export const publicClient = createPublicClient({ chain: sepolia, transport: http(import.meta.env.VITE_SEPOLIA_RPC_URL) })

const contract = { address: CONTRACT_ADDRESS, abi: MATERIA42_ABI } as const

/** The wallet injected by the browser extension, Phantom first */
export const getInjectedProvider = () => window.phantom?.ethereum ?? window.ethereum

export const createWallet = (provider: EIP1193Provider) => createWalletClient({ chain: sepolia, transport: custom(provider) })

// Metadata files never change on IPFS, so each one is fetched only once
const metadataCache = new Map<string, Promise<{ name: string; image: string }>>()
function fetchMetadata(uri: string) {
  if (!metadataCache.has(uri)) {
    metadataCache.set(uri, fetch(ipfsToHttp(uri)).then((response) => response.json()))
  }
  return metadataCache.get(uri)!
}

/** Reads the collection state from the contract and the metadata of all artworks from IPFS */
export async function loadCollection() {
  const [mintedCount, maxSupply] = (
    await publicClient.multicall({
      contracts: [
        { ...contract, functionName: 'nextTokenId' },
        { ...contract, functionName: 'MAX_SUPPLY' },
      ],
      allowFailure: false,
    })
  ).map(Number)

  const mintedIds = Array.from({ length: mintedCount }, (_, id) => BigInt(id))
  const [owners, tokenURIs] = await Promise.all([
    publicClient.multicall({ contracts: mintedIds.map((id) => ({ ...contract, functionName: 'ownerOf', args: [id] }) as const), allowFailure: false }),
    publicClient.multicall({ contracts: mintedIds.map((id) => ({ ...contract, functionName: 'tokenURI', args: [id] }) as const), allowFailure: false }),
  ])

  const artworks = await Promise.all(
    Array.from({ length: maxSupply }, async (_, tokenId): Promise<Artwork> => {
      const isMinted = tokenId < mintedCount
      // Minted tokens use the URI stored on-chain; unminted ones are previewed from the same IPFS folder
      const metadata = await fetchMetadata(isMinted ? tokenURIs[tokenId] : `${METADATA_BASE_URI}${tokenId}.json`)
      return { tokenId, name: metadata.name, image: ipfsToHttp(metadata.image), owner: isMinted ? owners[tokenId] : undefined }
    }),
  )

  return { mintedCount, maxSupply, artworks }
}
