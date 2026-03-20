//SPDX-License-Identifier: MIT

pragma solidity ^0.8.24;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/// @title BagleToken
/// @author Aryan Pandey
/// @notice ERC20 token used to fund and distribute the Merkle airdrop.
/// @dev Minting is restricted to the contract owner.
contract BagleToken is ERC20, Ownable {
    /// @notice Initializes the Bagle token and sets the initial owner.
    /// @dev The owner is set to the deployer by passing msg.sender to Ownable.
    constructor() ERC20("Bagle", "BAGLE") Ownable(msg.sender) {}

    /// @notice Mints new BAGLE tokens to a recipient.
    /// @dev Callable only by the owner.
    /// @param to Recipient address receiving the newly minted tokens.
    /// @param amount Number of tokens to mint in wei units (18 decimals).
    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }
}
