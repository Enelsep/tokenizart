// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {VmSafe} from "forge-std/Vm.sol";
import {Materia42} from "src/Materia42.sol";

/// @notice Deploys the 42 Materia collection, using the metadata folder uploaded by upload_metadata.sh
/// @dev Run through deployment/deploy.sh. Paths are relative to code/, the Foundry project root.
contract DeployMateria42 is Script {
    string constant METADATA_CID_FILE = "../deployment/metadata_cid.txt";
    string constant CONTRACT_ADDRESS_FILE = "../deployment/contract_address.txt";

    function run() external returns (Materia42 collection) {
        string memory metadataCid = vm.trim(vm.readFile(METADATA_CID_FILE));
        string memory metadataBaseURI = string.concat("ipfs://", metadataCid, "/");

        vm.startBroadcast();
        collection = new Materia42(metadataBaseURI);
        vm.stopBroadcast();

        // Only record the address of a real deployment, not of a dry run
        if (vm.isContext(VmSafe.ForgeContext.ScriptBroadcast)) {
            vm.writeFile(CONTRACT_ADDRESS_FILE, vm.toString(address(collection)));
        }

        console.log("42 Materia deployed at:", address(collection));
        console.log("Metadata base URI:", metadataBaseURI);
    }
}
