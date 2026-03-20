//SPDX-License-Identifier: MIT

pragma solidity ^0.8.24;

import {Script} from "forge-std/Script.sol";
import {MerkleAirdrop} from "../src/MerkleAirdrop.sol";
import {BagleToken} from "../src/BagleToken.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract DeployMerkleAirdrop is Script {
    bytes32 private merkleRoot =
        0xaa5d581231e596618465a56aa0f5870ba6e20785fe436d5bfb82b08662ccc7c4;
    uint256 AMOUNT_TO_SEND = 1000 * 1e18;
    function run() external {
        deployAirdrop(msg.sender);
    }

    function deployAirdrop(
        address owner
    ) public returns (MerkleAirdrop, BagleToken) {
        vm.startBroadcast(owner);
        // Deploy the token
        BagleToken bagel = new BagleToken();
        MerkleAirdrop airdrop = new MerkleAirdrop(
            merkleRoot,
            IERC20(address(bagel))
        );

        bagel.mint(owner, AMOUNT_TO_SEND);
        IERC20(address(bagel)).transfer(address(airdrop), AMOUNT_TO_SEND);
        vm.stopBroadcast();
        return (airdrop, bagel);
    }
}
