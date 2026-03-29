// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity 0.8.34;

import {ERC20} from "lib/solmate/src/tokens/ERC20.sol";
import {Owned} from "lib/solmate/src/auth/Owned.sol";

import {Cashout} from "src/Cashout.sol";
import {DummyToken} from "src/DummyToken.sol";

// Transfer structure for making initial transfers on-deployment.
struct Transfer {
    address receiver;
    uint256 amount;
}

// Deployment structure for creating new dummy tokens.
struct TokenDeployment {
    string name;
    string symbol;
    uint8 decimals;
    uint256 supply;
    Transfer[] transfers;
}

/// @title System Controller
/// @notice Initiates the deployment of dummy tokens for the given "real token". Also handles
///         deployment of the Cashout system, initial address balances, and manages which contracts
///         are "in-protocol".
contract SystemController is Owned(msg.sender) {
    /// @notice Lock to only allow initiation once.
    bool public initiated;

    /// @notice Initiates the system controller.
    /// @dev Real token must have already been transferred to this address.
    /// @dev Initiates the Cashout system internally.
    /// @param realToken Real token to use for prize pool.
    /// @param tokenDeployments Token metadata and initial balances to set.
    function initiate(
        ERC20 realToken,
        TokenDeployment[] calldata tokenDeployments
    ) public onlyOwner returns (Cashout cashout, ERC20[] memory dummyTokens) {
        require(!initiated, "already initiated");

        uint256 realTokenBalance = realToken.balanceOf(address(this));

        require(realTokenBalance > 0, "real token must be transferred in before initiation");

        cashout = new Cashout{salt: bytes32(uint256(0x01))}();

        dummyTokens = new ERC20[](tokenDeployments.length);

        for (uint256 i; i < tokenDeployments.length; i++) {
            TokenDeployment calldata deployment = tokenDeployments[i];

            dummyTokens[i] = new DummyToken{salt: bytes32(i)}(
                string.concat("Dummy ", deployment.name),
                string.concat("DUM_", deployment.symbol),
                deployment.decimals,
                deployment.supply,
                address(cashout)
            );

            for (uint256 j; j < deployment.transfers.length; j++) {
                Transfer calldata transfer = deployment.transfers[j];

                dummyTokens[i].transfer(transfer.receiver, transfer.amount);
            }
        }

        require(realToken.transfer(address(cashout), realTokenBalance));

        cashout.initiate(realToken, dummyTokens);

        initiated = true;
    }

    /// @notice Adds which addresses are in-protocol.
    /// @dev The dummy tokens only allow in-protocol addresses to transfer tokens freely. Any
    /// addresses not in-protocol may ONLY make a transfer to the cashout system to trade in for
    /// real tokens.
    /// @param dummyTokens Dummy Tokens to send in-protocol registrations to.
    /// @param inProtocol Which addresses may move tokens freely.
    function addInProtocol(ERC20[] memory dummyTokens, address[] calldata inProtocol) public onlyOwner {
        for (uint256 i; i < dummyTokens.length; i++) {
            DummyToken(address(dummyTokens[i])).addToProtocol(inProtocol);
        }
    }
}
