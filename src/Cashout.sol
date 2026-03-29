// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity 0.8.34;

import {ERC20} from "lib/solmate/src/tokens/ERC20.sol";
import {Owned} from "lib/solmate/src/auth/Owned.sol";

/// @title Cashout System
/// @notice Holds the prize pool and releases a portion of it based on the dummy tokens traded in.
///         Tokens are registered during initiation.
/// @dev This contract MUST NOT be deployed or managed directly, but rather through the
///      SystemController contract.
contract Cashout is Owned(msg.sender) {
    event CashedOut(
        address indexed caller,
        address indexed receiver,
        ERC20 indexed token,
        uint256 tokenIn,
        uint256 payout
    );

    /// @notice The "real" token (prize pool token).
    ERC20 public realToken;

    /// @notice The dummy tokens to cashout by successful protocol attackers.
    mapping(ERC20 => bool) public dummyTokens;

    /// @notice Lock to only allow initiation once.
    bool public initiated;

    /// @notice Total supply of all dummy tokens (used for computing payout).
    uint256 public dummyTokensSupply;

    /// @notice Total prize pool of real tokens (used for computing payout).
    uint256 public prizePool;

    /// @notice Initiates the cashout system.
    /// @param _realToken Real token with which to pay out.
    /// @param _dummyTokens Tokens which must be cashed in.
    function initiate(ERC20 _realToken, ERC20[] calldata _dummyTokens) public onlyOwner {
        require(!initiated, "already initiated");

        realToken = _realToken;
        prizePool = _realToken.balanceOf(address(this));

        uint256 supply = 0;

        for (uint256 i; i < _dummyTokens.length; i++) {
            ERC20 dummyToken = _dummyTokens[i];

            dummyTokens[dummyToken] = true;

            supply += dummyToken.totalSupply();
        }

        dummyTokensSupply = supply;

        initiated = true;
    }

    /// @notice Cashout for dummy tokens to be paid out in real tokens.
    /// @dev Callable by anyone with dummy tokens.
    /// @param receiver Receiver of the payout.
    /// @param dummyToken Dummy token to cashout.
    function cashout(address receiver, ERC20 dummyToken) public {
        require(dummyTokens[dummyToken], "not valid token");

        uint256 balance = dummyToken.balanceOf(msg.sender);

        require(dummyToken.transferFrom(msg.sender, address(this), balance));

        uint256 payout = (balance * prizePool) / dummyTokensSupply;

        require(realToken.transfer(receiver, payout));

        emit CashedOut(msg.sender, receiver, dummyToken, balance, payout);
    }
}
