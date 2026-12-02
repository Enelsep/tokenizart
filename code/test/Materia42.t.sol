// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {Materia42} from "../src/Materia42.sol";
import {IERC721Errors} from "@openzeppelin/contracts/interfaces/draft-IERC6093.sol";
import {IERC721} from "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import {IERC721Metadata} from "@openzeppelin/contracts/token/ERC721/extensions/IERC721Metadata.sol";
import {ERC721Holder} from "@openzeppelin/contracts/token/ERC721/utils/ERC721Holder.sol";

/// @dev A contract with no onERC721Received function, so it cannot receive tokens through _safeMint
contract NonReceiver {
    function mintFrom(Materia42 collection) external {
        collection.mint();
    }
}

/// @dev A malicious receiver that calls mint() again while receiving its first token
contract ReentrantMinter is ERC721Holder {
    function mintFrom(Materia42 collection) external {
        collection.mint();
    }

    function onERC721Received(address, address, uint256, bytes memory) public override returns (bytes4) {
        Materia42(msg.sender).mint();
        return this.onERC721Received.selector;
    }
}

contract Materia42Test is Test {
    string constant BASE_URI = "ipfs://bafybeidsrm6h23z6db7jwijufiyxjag5ysj6xh6ax22jx3tys2hzouvmp4/";

    Materia42 collection;
    address alice = makeAddr("alice");
    address bob = makeAddr("bob");

    function setUp() public {
        collection = new Materia42(BASE_URI);
    }

    /// @dev Mints the next token as `minter`
    function mintAs(address minter) internal returns (uint256) {
        vm.prank(minter);
        return collection.mint();
    }

    // ---------- Deployment ----------

    function test_Deployment_SetsCollectionInfo() public view {
        assertEq(collection.name(), "42 Materia");
        assertEq(collection.symbol(), "MAT42");
        assertEq(collection.ARTIST(), "epesnel");
        assertEq(collection.MAX_SUPPLY(), 7);
        assertEq(collection.nextTokenId(), 0);
    }

    function test_SupportsErc721Interfaces() public view {
        assertTrue(collection.supportsInterface(type(IERC721).interfaceId));
        assertTrue(collection.supportsInterface(type(IERC721Metadata).interfaceId));
    }

    // ---------- Minting ----------

    function test_Mint_AnyoneMintsToThemselvesInOrder() public {
        assertEq(mintAs(alice), 0);
        assertEq(mintAs(bob), 1);

        assertEq(collection.ownerOf(0), alice);
        assertEq(collection.ownerOf(1), bob);
        assertEq(collection.balanceOf(alice), 1);
        assertTrue(collection.hasMinted(alice));
        assertEq(collection.nextTokenId(), 2);
    }

    function test_Mint_EmitsTransferFromZeroAddress() public {
        vm.expectEmit(true, true, true, true, address(collection));
        emit IERC721.Transfer(address(0), alice, 0);
        mintAs(alice);
    }

    function test_Mint_RevertsOnSecondMintFromSameWallet() public {
        mintAs(alice);
        vm.prank(alice);
        vm.expectRevert(abi.encodeWithSelector(Materia42.AlreadyMinted.selector, alice));
        collection.mint();
    }

    function test_Mint_RevertsEvenAfterTransferringTheFirstToken() public {
        mintAs(alice);
        vm.prank(alice);
        collection.transferFrom(alice, bob, 0);
        // Alice holds nothing anymore, but she already used her mint
        assertEq(collection.balanceOf(alice), 0);

        vm.prank(alice);
        vm.expectRevert(abi.encodeWithSelector(Materia42.AlreadyMinted.selector, alice));
        collection.mint();
    }

    function test_Mint_RevertsAfterMaxSupply() public {
        for (uint256 i = 0; i < collection.MAX_SUPPLY(); i++) {
            mintAs(makeAddr(string.concat("collector", vm.toString(i))));
        }
        assertEq(collection.nextTokenId(), 7);

        vm.prank(alice);
        vm.expectRevert(Materia42.MaxSupplyReached.selector);
        collection.mint();
    }

    function test_Mint_RevertsForContractThatCannotReceive() public {
        NonReceiver nonReceiver = new NonReceiver();
        vm.expectRevert(abi.encodeWithSelector(IERC721Errors.ERC721InvalidReceiver.selector, address(nonReceiver)));
        nonReceiver.mintFrom(collection);
        // The failed mint is rolled back, so token 0 is still available and the wallet can retry
        assertEq(collection.nextTokenId(), 0);
        assertFalse(collection.hasMinted(address(nonReceiver)));
    }

    function test_Mint_ReentrancyCannotMintTwice() public {
        ReentrantMinter attacker = new ReentrantMinter();
        // The nested mint() sees hasMinted == true and reverts, which reverts the whole transaction
        vm.expectRevert(abi.encodeWithSelector(Materia42.AlreadyMinted.selector, address(attacker)));
        attacker.mintFrom(collection);
        assertEq(collection.nextTokenId(), 0);
    }

    // ---------- Metadata ----------

    function test_TokenURI_PointsToJsonOnIpfs() public {
        mintAs(alice);
        mintAs(bob);
        assertEq(collection.tokenURI(0), string.concat(BASE_URI, "0.json"));
        assertEq(collection.tokenURI(1), string.concat(BASE_URI, "1.json"));
    }

    function test_TokenURI_RevertsForUnmintedToken() public {
        vm.expectRevert(abi.encodeWithSelector(IERC721Errors.ERC721NonexistentToken.selector, 3));
        collection.tokenURI(3);
    }

    function test_OwnerOf_RevertsForUnmintedToken() public {
        vm.expectRevert(abi.encodeWithSelector(IERC721Errors.ERC721NonexistentToken.selector, 0));
        collection.ownerOf(0);
    }

    // ---------- Transfers ----------

    function test_Transfer_HolderCanTransfer() public {
        mintAs(alice);
        vm.prank(alice);
        collection.transferFrom(alice, bob, 0);
        assertEq(collection.ownerOf(0), bob);
    }

    function test_Transfer_RevertsForNonHolder() public {
        mintAs(alice);
        vm.prank(bob);
        vm.expectRevert(abi.encodeWithSelector(IERC721Errors.ERC721InsufficientApproval.selector, bob, 0));
        collection.transferFrom(alice, bob, 0);
    }

    function test_Transfer_ApprovedAddressCanTransfer() public {
        mintAs(alice);
        vm.prank(alice);
        collection.approve(bob, 0);
        vm.prank(bob);
        collection.transferFrom(alice, bob, 0);
        assertEq(collection.ownerOf(0), bob);
    }

    // ---------- Fuzz ----------

    /// @dev Whoever the caller is (except contracts without a receiver), they get exactly one token
    function testFuzz_Mint_OnePerWallet(address minter) public {
        vm.assume(minter != address(0) && minter.code.length == 0);
        assertEq(mintAs(minter), 0);
        assertEq(collection.ownerOf(0), minter);

        vm.prank(minter);
        vm.expectRevert(abi.encodeWithSelector(Materia42.AlreadyMinted.selector, minter));
        collection.mint();
    }
}
