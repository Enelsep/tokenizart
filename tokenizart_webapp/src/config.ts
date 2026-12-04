// Deployed Materia42 contract on Sepolia (same value as deployment/contract_address.txt)
export const CONTRACT_ADDRESS = '0xFeAC7e83A4E866ef807f1910a5e8D50B69267858'

// Metadata folder on IPFS (same value as deployment/metadata_cid.txt), used to preview unminted artworks
export const METADATA_BASE_URI = 'ipfs://bafybeidsrm6h23z6db7jwijufiyxjag5ysj6xh6ax22jx3tys2hzouvmp4/'

const IPFS_GATEWAY = 'https://gateway.pinata.cloud/ipfs/'
export const ETHERSCAN_URL = 'https://sepolia.etherscan.io'

/** Turns an ipfs:// link into an https link that browsers can load */
export const ipfsToHttp = (uri: string) => uri.replace('ipfs://', IPFS_GATEWAY)

// Only the parts of the Materia42 ABI that the website uses
export const MATERIA42_ABI = [
  { type: 'function', name: 'mint', inputs: [], outputs: [{ name: 'tokenId', type: 'uint256' }], stateMutability: 'nonpayable' },
  { type: 'function', name: 'nextTokenId', inputs: [], outputs: [{ type: 'uint256' }], stateMutability: 'view' },
  { type: 'function', name: 'MAX_SUPPLY', inputs: [], outputs: [{ type: 'uint256' }], stateMutability: 'view' },
  { type: 'function', name: 'ownerOf', inputs: [{ name: 'tokenId', type: 'uint256' }], outputs: [{ type: 'address' }], stateMutability: 'view' },
  { type: 'function', name: 'tokenURI', inputs: [{ name: 'tokenId', type: 'uint256' }], outputs: [{ type: 'string' }], stateMutability: 'view' },
  {
    type: 'event',
    name: 'Transfer',
    inputs: [
      { name: 'from', type: 'address', indexed: true },
      { name: 'to', type: 'address', indexed: true },
      { name: 'tokenId', type: 'uint256', indexed: true },
    ],
  },
  { type: 'error', name: 'MaxSupplyReached', inputs: [] },
] as const
