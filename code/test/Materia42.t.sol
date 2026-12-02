// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {Materia42} from "../src/Materia42.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {IERC721Errors} from "@openzeppelin/contracts/interfaces/draft-IERC6093.sol";
import {IERC721} from "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import {IERC721Metadata} from "@openzeppelin/contracts/token/ERC721/extensions/IERC721Metadata.sol";

/// @dev A contract with no onERC721Received function, so it cannot receive tokens through _safeMint
contract NonReceiver {}

contract Materia42Test is Test {
    string constant BASE_URI = "ipfs://bafybeidsrm6h23z6db7jwijufiyxjag5ysj6xh6ax22jx3tys2hzouvmp4/";

    Materia42 collection;
    address owner = makeAddr("owner");
    address alice = makeAddr("alice");
    address bob = makeAddr("bob");

    function setUp() public {
        collection = new Materia42(owner, BASE_URI);
    }

    /// @dev Mints the next token to `recipient` as the owner
    function mintAsOwner(address recipient) internal returns (uint256) {
        vm.prank(owner);
        return collection.mint(recipient);
    }

    // ---------- Deployment ----------

    function test_Deployment_SetsCollectionInfo() public view {
        assertEq(collection.name(), "42 Materia");
        assertEq(collection.symbol(), "MAT42");
        assertEq(collection.ARTIST(), "epesnel");
        assertEq(collection.MAX_SUPPLY(), 7);
        assertEq(collection.owner(), owner);
        assertEq(collection.nextTokenId(), 0);
    }

    function test_Deployment_RevertsWithZeroOwner() public {
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableInvalidOwner.selector, address(0)));
        new Materia42(address(0), BASE_URI);
    }

    function test_SupportsErc721Interfaces() public view {
        assertTrue(collection.supportsInterface(type(IERC721).interfaceId));
        assertTrue(collection.supportsInterface(type(IERC721Metadata).interfaceId));
    }

    // ---------- Minting ----------

    function test_Mint_OwnerMintsInOrder() public {
        assertEq(mintAsOwner(alice), 0);
        assertEq(mintAsOwner(bob), 1);

        assertEq(collection.ownerOf(0), alice);
        assertEq(collection.ownerOf(1), bob);
        assertEq(collection.balanceOf(alice), 1);
        assertEq(collection.nextTokenId(), 2);
    }

    function test_Mint_EmitsTransferFromZeroAddress() public {
        vm.expectEmit(true, true, true, true, address(collection));
        emit IERC721.Transfer(address(0), alice, 0);
        mintAsOwner(alice);
    }

    function test_Mint_RevertsForNonOwner() public {
        vm.prank(alice);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, alice));
        collection.mint(alice);
    }

    function test_Mint_RevertsAfterMaxSupply() public {
        for (uint256 i = 0; i < collection.MAX_SUPPLY(); i++) {
            mintAsOwner(alice);
        }
        assertEq(collection.balanceOf(alice), 7);

        vm.prank(owner);
        vm.expectRevert(Materia42.MaxSupplyReached.selector);
        collection.mint(alice);
    }

    function test_Mint_RevertsToZeroAddress() public {
        vm.prank(owner);
        vm.expectRevert(abi.encodeWithSelector(IERC721Errors.ERC721InvalidReceiver.selector, address(0)));
        collection.mint(address(0));
    }

    function test_Mint_RevertsToContractThatCannotReceive() public {
        address nonReceiver = address(new NonReceiver());
        vm.prank(owner);
        vm.expectRevert(abi.encodeWithSelector(IERC721Errors.ERC721InvalidReceiver.selector, nonReceiver));
        collection.mint(nonReceiver);
        // The failed mint is rolled back, so token 0 is still available
        assertEq(collection.nextTokenId(), 0);
    }

    // ---------- Metadata ----------

    function test_TokenURI_PointsToJsonOnIpfs() public {
        mintAsOwner(alice);
        mintAsOwner(alice);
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
        mintAsOwner(alice);
        vm.prank(alice);
        collection.transferFrom(alice, bob, 0);
        assertEq(collection.ownerOf(0), bob);
    }

    function test_Transfer_ContractOwnerCannotMoveSomeoneElsesToken() public {
        mintAsOwner(alice);
        vm.prank(owner);
        vm.expectRevert(abi.encodeWithSelector(IERC721Errors.ERC721InsufficientApproval.selector, owner, 0));
        collection.transferFrom(alice, owner, 0);
    }

    function test_Transfer_ApprovedAddressCanTransfer() public {
        mintAsOwner(alice);
        vm.prank(alice);
        collection.approve(bob, 0);
        vm.prank(bob);
        collection.transferFrom(alice, bob, 0);
        assertEq(collection.ownerOf(0), bob);
    }

    // ---------- Ownership ----------

    function test_Ownership_TransferNeedsAcceptance() public {
        vm.prank(owner);
        collection.transferOwnership(alice);
        // Ownership does not move until the new owner accepts it
        assertEq(collection.owner(), owner);
        assertEq(collection.pendingOwner(), alice);

        vm.prank(alice);
        collection.acceptOwnership();
        assertEq(collection.owner(), alice);

        // The previous owner lost the right to mint
        vm.prank(owner);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, owner));
        collection.mint(owner);
    }

    function test_Ownership_OnlyPendingOwnerCanAccept() public {
        vm.prank(owner);
        collection.transferOwnership(alice);
        vm.prank(bob);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, bob));
        collection.acceptOwnership();
    }

    function test_Ownership_NonOwnerCannotTransferOwnership() public {
        vm.prank(alice);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, alice));
        collection.transferOwnership(alice);
    }

    // ---------- Fuzz ----------

    /// @dev Any address other than the owner is refused, whatever it is
    function testFuzz_Mint_RevertsForAnyNonOwner(address caller) public {
        vm.assume(caller != owner);
        vm.prank(caller);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, caller));
        collection.mint(caller);
    }
}
