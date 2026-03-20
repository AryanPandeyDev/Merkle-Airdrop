//SPDX-License-Identifier: MIT

pragma solidity ^0.8.24;

import {
    MerkleProof
} from "@openzeppelin/contracts/utils/cryptography/MerkleProof.sol";
import {
    SafeERC20
} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {EIP712} from "@openzeppelin/contracts/utils/cryptography/EIP712.sol";
import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";

/// @title MerkleAirdrop
/// @author Aryan Pandey
/// @notice Signature-gated Merkle airdrop distributor for an ERC20 token.
/// @dev A claim succeeds only if the account has not claimed before, the EIP-712 signature is valid,
/// and the provided Merkle proof matches the configured root.
contract MerkleAirdrop is EIP712 {
    /// @notice Reverts when a provided Merkle proof does not match the stored Merkle root.
    error MerkleAirdrop__InvalidProof();
    /// @notice Reverts when an account attempts to claim more than once.
    error MerkleAirdrop__AlreadyClaimed();
    /// @notice Reverts when an account signature does not recover to the expected signer.
    error MerkleAirdrop__InvalidSignature();

    /// @notice Emitted after a successful claim.
    /// @param account Address that receives the airdrop tokens.
    /// @param amount Amount of tokens transferred to the account.
    event Claim(address indexed account, uint256 amount);

    /// @notice Typed data payload used for claim signatures.
    struct AirdropClaim {
        /// @notice Address authorized to claim.
        address account;
        /// @notice Amount authorized for claim.
        uint256 amount;
    }

    /// @dev Reserved storage array for potential claimer tracking extensions.
    address[] claimers;
    /// @dev Immutable Merkle root used for proof verification.
    bytes32 private immutable i_merkleRoot;
    /// @dev Immutable ERC20 token distributed by this airdrop.
    IERC20 private immutable i_airdropToken;
    /// @dev Tracks whether an address has already claimed.
    mapping(address => bool) private s_hasClaimed;
    /// @dev Type hash for EIP-712 encoding of AirdropClaim.
    bytes32 private constant MESSAGE_TYPEHASH =
        keccak256("AirdropClaim(address account,uint256 amount)");

    using SafeERC20 for IERC20;

    constructor(
        bytes32 merkleRoot,
        IERC20 airdropToken
    ) EIP712("MerkleAirdrop", "1") {
        i_merkleRoot = merkleRoot;
        i_airdropToken = airdropToken;
    }

    /// @notice Claims airdropped tokens for an account.
    /// @dev Anyone may submit the transaction, but a valid account signature is required.
    /// @param account Address to claim for.
    /// @param amount Token amount to claim.
    /// @param merkleProof Merkle proof proving `(account, amount)` is part of the root.
    /// @param v Recovery byte of the ECDSA signature.
    /// @param r R value of the ECDSA signature.
    /// @param s S value of the ECDSA signature.
    function claim(
        address account,
        uint256 amount,
        bytes32[] calldata merkleProof,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external {
        if (s_hasClaimed[account]) {
            revert MerkleAirdrop__AlreadyClaimed();
        }

        if (!_isValidSignature(account, getMessage(account, amount), v, r, s)) {
            revert MerkleAirdrop__InvalidSignature();
        }
        bytes32 leaf = keccak256(
            bytes.concat(keccak256(abi.encode(account, amount)))
        );
        if (!MerkleProof.verify(merkleProof, i_merkleRoot, leaf)) {
            revert MerkleAirdrop__InvalidProof();
        }
        s_hasClaimed[account] = true;
        emit Claim(account, amount);
        i_airdropToken.safeTransfer(account, amount);
    }

    /// @notice Returns the Merkle root used to validate claims.
    /// @return The configured Merkle root.
    function getMerkleRoot() external view returns (bytes32) {
        return i_merkleRoot;
    }

    /// @notice Validates that a digest was signed by the expected account.
    /// @param account Expected signer address.
    /// @param digest EIP-712 digest that was signed.
    /// @param v Recovery byte of the ECDSA signature.
    /// @param r R value of the ECDSA signature.
    /// @param s S value of the ECDSA signature.
    /// @return True if the recovered signer equals `account`.
    function _isValidSignature(
        address account,
        bytes32 digest,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) internal pure returns (bool) {
        (address actualSigner, , ) = ECDSA.tryRecover(digest, v, r, s);
        return actualSigner == account;
    }

    /// @notice Computes the EIP-712 digest used for claim signing.
    /// @param account Address authorized to claim.
    /// @param amount Amount authorized to claim.
    /// @return EIP-712 typed data digest for `(account, amount)`.
    function getMessage(
        address account,
        uint256 amount
    ) public view returns (bytes32) {
        return
            _hashTypedDataV4(
                keccak256(
                    abi.encode(
                        MESSAGE_TYPEHASH,
                        AirdropClaim({account: account, amount: amount})
                    )
                )
            );
    }

    /// @notice Returns the ERC20 token distributed by the airdrop.
    /// @return ERC20 token instance used for payouts.
    function getAirdropToken() external view returns (IERC20) {
        return i_airdropToken;
    }
}
