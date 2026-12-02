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

/// @dev A receiver that calls mint() a second time while receiving its first token
contract ReentrantMinter is ERC721Holder {
    bool private hasReentered;

    function mintFrom(Materia42 collection) external {
        collection.mint();
    }

    function onERC721Received(address, address, uint256, bytes memory) public override returns (bytes4) {
        if (!hasReentered) {
            hasReentered = true;
            Materia42(msg.sender).mint();
        }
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
        assertEq(collection.nextTokenId(), 2);
    }

    function test_Mint_SameWalletCanMintSeveralTokens() public {
        assertEq(mintAs(alice), 0);
        assertEq(mintAs(alice), 1);
        assertEq(collection.balanceOf(alice), 2);
    }

    function test_Mint_EmitsTransferFromZeroAddress() public {
        vm.expectEmit(true, true, true, true, address(collection));
        emit IERC721.Transfer(address(0), alice, 0);
        mintAs(alice);
    }

    function test_Mint_RevertsAfterMaxSupply() public {
        for (uint256 i = 0; i < collection.MAX_SUPPLY(); i++) {
            mintAs(alice);
        }
        assertEq(collection.balanceOf(alice), 7);
        assertEq(collection.nextTokenId(), 7);

        vm.prank(bob);
        vm.expectRevert(Materia42.MaxSupplyReached.selector);
        collection.mint();
    }

    function test_Mint_RevertsForContractThatCannotReceive() public {
        NonReceiver nonReceiver = new NonReceiver();
        vm.expectRevert(abi.encodeWithSelector(IERC721Errors.ERC721InvalidReceiver.selector, address(nonReceiver)));
        nonReceiver.mintFrom(collection);
        // The failed mint is rolled back, so token 0 is still available
        assertEq(collection.nextTokenId(), 0);
    }

    function test_Mint_ReentrancyGetsNextIdWithoutOverwriting() public {
        ReentrantMinter reentrantMinter = new ReentrantMinter();
        reentrantMinter.mintFrom(collection);
        // The nested mint() received token 1, token 0 was not minted twice
        assertEq(collection.ownerOf(0), address(reentrantMinter));
        assertEq(collection.ownerOf(1), address(reentrantMinter));
        assertEq(collection.balanceOf(address(reentrantMinter)), 2);
        assertEq(collection.nextTokenId(), 2);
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

    /// @dev Any wallet (except contracts without a receiver) can mint any number of tokens up to MAX_SUPPLY
    function testFuzz_Mint_AnyWalletAnyAmount(address minter, uint256 amount) public {
        vm.assume(minter != address(0) && minter.code.length == 0);
        amount = bound(amount, 1, collection.MAX_SUPPLY());

        for (uint256 i = 0; i < amount; i++) {
            assertEq(mintAs(minter), i);
            assertEq(collection.ownerOf(i), minter);
        }
        assertEq(collection.balanceOf(minter), amount);
    }
}
