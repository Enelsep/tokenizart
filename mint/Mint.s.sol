// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {Materia42} from "src/Materia42.sol";

/// @notice Mints the next 42 Materia token to the wallet running the script (one per wallet)
/// @dev Run through mint/mint.sh. Reads the contract address saved by the deploy script.
contract MintMateria42 is Script {
    string constant CONTRACT_ADDRESS_FILE = "../deployment/contract_address.txt";

    function run() external returns (uint256 tokenId) {
        Materia42 collection = Materia42(vm.parseAddress(vm.trim(vm.readFile(CONTRACT_ADDRESS_FILE))));

        vm.startBroadcast();
        tokenId = collection.mint();
        vm.stopBroadcast();

        console.log("Minted token id:", tokenId);
        console.log("Owner (ownerOf):", collection.ownerOf(tokenId));
        console.log("Token URI:", collection.tokenURI(tokenId));
    }
}
