// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {Ownable2Step} from "@openzeppelin/contracts/access/Ownable2Step.sol";
import {Strings} from "@openzeppelin/contracts/utils/Strings.sol";

/// @title 42 Materia
/// @author epesnel
/// @notice ERC-721 collection of 7 artworks: strange textured materials forming the number 42,
///         displayed as museum art. Images and metadata are stored on IPFS.
/// @dev Token N's metadata lives at `<baseURI>N.json`. Only the contract owner can mint,
///      the supply is capped at MAX_SUPPLY and the base URI cannot be changed after deployment.
contract Materia42 is ERC721, Ownable2Step {
    using Strings for uint256;

    /// @notice Number of artworks in the collection (one token per image on IPFS)
    uint256 public constant MAX_SUPPLY = 7;

    /// @notice Login of the artist, also written in every token's metadata
    string public constant ARTIST = "epesnel";

    /// @notice Token id that the next call to `mint` will create (also the number of tokens minted so far)
    uint256 public nextTokenId;

    /// @dev IPFS folder holding the metadata files, e.g. "ipfs://<CID>/". Set once in the constructor.
    string private _metadataBaseURI;

    /// @notice Thrown when the owner tries to mint more than MAX_SUPPLY tokens
    error MaxSupplyReached();

    /// @param initialOwner Address allowed to mint (the deployer's wallet)
    /// @param metadataBaseURI IPFS folder of the metadata, ending with a slash
    constructor(address initialOwner, string memory metadataBaseURI)
        ERC721("42 Materia", "MAT42")
        Ownable(initialOwner)
    {
        _metadataBaseURI = metadataBaseURI;
    }

    /// @notice Mints the next artwork of the collection to `recipient`
    /// @dev Tokens are minted in order (0, 1, 2...) so token N always matches image N.
    ///      `_safeMint` refuses contracts that cannot receive ERC-721 tokens.
    /// @return tokenId Id of the newly minted token
    function mint(address recipient) external onlyOwner returns (uint256 tokenId) {
        tokenId = nextTokenId;
        if (tokenId >= MAX_SUPPLY) revert MaxSupplyReached();
        // Update state before the external call made by _safeMint (checks-effects-interactions)
        nextTokenId = tokenId + 1;
        _safeMint(recipient, tokenId);
    }

    /// @notice Returns the IPFS link to the metadata of `tokenId`, e.g. "ipfs://<CID>/3.json"
    /// @dev Reverts with ERC721NonexistentToken if the token has not been minted
    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        _requireOwned(tokenId);
        return string.concat(_baseURI(), tokenId.toString(), ".json");
    }

    /// @dev Used by ERC721 and by tokenURI above
    function _baseURI() internal view override returns (string memory) {
        return _metadataBaseURI;
    }
}
