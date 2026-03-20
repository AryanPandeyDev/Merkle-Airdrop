//SPDX-License-Identifier: MIT

pragma solidity ^0.8.24;

import {Test, console} from "forge-std/Test.sol";
import {MerkleAirdrop} from "../src/MerkleAirdrop.sol";
import {BagleToken} from "../src/BagleToken.sol";
import {DeployMerkleAirdrop} from "../script/DeployMerkleAirdrop.s.sol";

contract MerkleAirdropTest is Test {
    BagleToken private bagel;
    MerkleAirdrop private airdrop;
    uint256 userPrivKey;
    address user;
    address gasPayer;

    uint256 amount = 25 * 1e18;
    uint256 amountToSend = 1000 * 1e18;
    bytes32 proofOne =
        0x0fd7c981d39bece61f7499702bf59b3114a90e66b51ba2c53abdf7b62986c00a;
    bytes32 proofTwo =
        0xe5ebd1e1b5a5478a944ecab36a9a954ac3b6b8216875f6524caa7a1d87096576;
    bytes32[] private proof = [proofOne, proofTwo];

    bytes32 private merkleRoot =
        0xaa5d581231e596618465a56aa0f5870ba6e20785fe436d5bfb82b08662ccc7c4;

    function setUp() public {
        (user, userPrivKey) = makeAddrAndKey("user");
        DeployMerkleAirdrop deployer = new DeployMerkleAirdrop();
        (airdrop, bagel) = deployer.deployAirdrop(address(user));
        gasPayer = makeAddr("gasPayer");
    }

    function testUsersCanClaim() public {
        uint256 startingBalance = bagel.balanceOf(user);
        bytes32 digest = airdrop.getMessage(user, amount);
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(userPrivKey, digest);
        vm.prank(gasPayer);
        airdrop.claim(user, amount, proof, v, r, s);
        uint256 endingBalance = bagel.balanceOf(user);
        assertEq(endingBalance - startingBalance, amount);
    }
}
