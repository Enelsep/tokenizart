import { useCallback, useEffect, useState } from 'react'
import { BaseError, parseEventLogs, type Address } from 'viem'
import { sepolia } from 'viem/chains'
import { createWallet, getInjectedProvider, loadCollection, publicClient, type Artwork } from './chain'
import { CONTRACT_ADDRESS, ETHERSCAN_URL, MATERIA42_ABI } from './config'

const shortAddress = (address: Address) => `${address.slice(0, 6)}…${address.slice(-4)}`

/** Readable message from a viem or wallet error */
const errorMessage = (error: unknown) => (error instanceof BaseError ? error.shortMessage : String(error))

type Collection = Awaited<ReturnType<typeof loadCollection>>

// Remembers that the visitor disconnected, so the wallet is not reconnected automatically on reload.
// Browser storage can be unavailable (e.g. private mode): the page then simply forgets the choice.
const DISCONNECTED_KEY = 'materia42-disconnected'
const isMarkedDisconnected = () => {
  try {
    return localStorage.getItem(DISCONNECTED_KEY) === 'true'
  } catch {
    return false
  }
}
const markDisconnected = (disconnected: boolean) => {
  try {
    if (disconnected) localStorage.setItem(DISCONNECTED_KEY, 'true')
    else localStorage.removeItem(DISCONNECTED_KEY)
  } catch {
    // Nothing to do: the choice just won't survive a reload
  }
}

function App() {
  const [collection, setCollection] = useState<Collection>()
  const [account, setAccount] = useState<Address>()
  const [isWalletMenuOpen, setIsWalletMenuOpen] = useState(false)
  const [isMinting, setIsMinting] = useState(false)
  const [status, setStatus] = useState<{ text: string; link?: string }>()

  const refreshCollection = useCallback(() => {
    loadCollection()
      .then(setCollection)
      .catch((error) => setStatus({ text: `Could not load the collection: ${errorMessage(error)}` }))
  }, [])

  useEffect(refreshCollection, [refreshCollection])

  // Restore an already authorized account and follow account changes made in the wallet
  useEffect(() => {
    const provider = getInjectedProvider()
    if (!provider) return
    const onAccountsChanged = (accounts: Address[]) => {
      if (!isMarkedDisconnected()) setAccount(accounts[0])
    }
    provider.request({ method: 'eth_accounts' }).then(onAccountsChanged)
    provider.on('accountsChanged', onAccountsChanged)
    return () => provider.removeListener('accountsChanged', onAccountsChanged)
  }, [])

  async function connectWallet() {
    const provider = getInjectedProvider()
    if (!provider) {
      setStatus({ text: 'No wallet found. Install Phantom or MetaMask to mint.' })
      return
    }
    try {
      const [address] = await createWallet(provider).requestAddresses()
      markDisconnected(false)
      setAccount(address)
      setStatus(undefined)
    } catch (error) {
      setStatus({ text: errorMessage(error) })
    }
  }

  async function disconnectWallet() {
    markDisconnected(true)
    setAccount(undefined)
    setIsWalletMenuOpen(false)
    setStatus(undefined)
    // Injected wallets have no standard "disconnect": revoke the site's permission where supported (MetaMask),
    // and ignore wallets that do not implement it
    try {
      await getInjectedProvider()?.request({ method: 'wallet_revokePermissions', params: [{ eth_accounts: {} }] })
    } catch {
      // Unsupported by this wallet: the page is disconnected anyway
    }
  }

  async function mintNextArtwork() {
    const provider = getInjectedProvider()
    if (!provider || !account) return
    setIsMinting(true)
    try {
      const wallet = createWallet(provider)
      await wallet.switchChain({ id: sepolia.id })
      // Simulating first surfaces contract errors (e.g. MaxSupplyReached) before asking for a signature
      const { request } = await publicClient.simulateContract({
        account,
        address: CONTRACT_ADDRESS,
        abi: MATERIA42_ABI,
        functionName: 'mint',
      })
      setStatus({ text: 'Confirm the transaction in your wallet…' })
      const hash = await wallet.writeContract(request)
      setStatus({ text: 'Minting… waiting for the block.', link: `${ETHERSCAN_URL}/tx/${hash}` })

      const receipt = await publicClient.waitForTransactionReceipt({ hash })
      const [transfer] = parseEventLogs({ abi: MATERIA42_ABI, logs: receipt.logs, eventName: 'Transfer' })
      setStatus({ text: `Token #${transfer.args.tokenId} is yours.`, link: `${ETHERSCAN_URL}/tx/${hash}` })
      refreshCollection()
    } catch (error) {
      setStatus({ text: errorMessage(error) })
    } finally {
      setIsMinting(false)
    }
  }

  const isSoldOut = collection !== undefined && collection.mintedCount >= collection.maxSupply

  return (
    <main className="museum">
      <nav className="top-bar">
        {account ? (
          <div className="wallet">
            <button className="button" onClick={() => setIsWalletMenuOpen(!isWalletMenuOpen)} aria-expanded={isWalletMenuOpen}>
              {shortAddress(account)}
            </button>
            {isWalletMenuOpen && (
              <div className="wallet-menu">
                <button onClick={disconnectWallet}>Disconnect wallet</button>
              </div>
            )}
          </div>
        ) : (
          <button className="button" onClick={connectWallet}>
            Connect wallet
          </button>
        )}
      </nav>

      <header className="hero">
        <h1>42Materia</h1>
        <p className="subtitle">Museum</p>
      </header>

      <section className="mint-panel">
        <p className="counter">{collection ? `${collection.mintedCount} / ${collection.maxSupply} minted` : ' '}</p>
        <button className="button" onClick={mintNextArtwork} disabled={!account || isMinting || isSoldOut}>
          {isSoldOut ? 'Sold out' : isMinting ? 'Minting…' : 'Mint next artwork'}
        </button>
        {status && (
          <p className="status">
            {status.text}{' '}
            {status.link && (
              <a href={status.link} target="_blank" rel="noreferrer">
                View on Etherscan
              </a>
            )}
          </p>
        )}
      </section>

      {collection ? (
        <section className="gallery">
          {collection.artworks.map((artwork) => (
            <ArtworkCard key={artwork.tokenId} artwork={artwork} account={account} />
          ))}
        </section>
      ) : (
        <p className="loading">Opening the museum…</p>
      )}

      <footer className="footer">
        Ethereum Sepolia ·{' '}
        <a href={`${ETHERSCAN_URL}/address/${CONTRACT_ADDRESS}`} target="_blank" rel="noreferrer">
          {shortAddress(CONTRACT_ADDRESS)}
        </a>
      </footer>
    </main>
  )
}

function ArtworkCard({ artwork, account }: { artwork: Artwork; account?: Address }) {
  const { tokenId, name, image, owner } = artwork
  const isOwnedByViewer = owner !== undefined && owner.toLowerCase() === account?.toLowerCase()

  return (
    <figure className={owner ? 'artwork' : 'artwork unminted'}>
      <div className="frame">
        {/* Blurred copy of the artwork behind it, so the glow takes the artwork's own colors */}
        <img className="glow" src={image} alt="" aria-hidden />
        <img className="art" src={image} alt={name} loading="lazy" />
      </div>
      <figcaption>
        <span className="title">{name}</span>
        <span className="label">
          #{tokenId} ·{' '}
          {owner ? (
            <a href={`${ETHERSCAN_URL}/nft/${CONTRACT_ADDRESS}/${tokenId}`} target="_blank" rel="noreferrer">
              {isOwnedByViewer ? 'Yours' : `Owned by ${shortAddress(owner)}`}
            </a>
          ) : (
            'Not minted yet'
          )}
        </span>
      </figcaption>
    </figure>
  )
}

export default App
