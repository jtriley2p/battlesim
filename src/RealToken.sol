// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity 0.8.34;

import {ERC20} from "lib/solmate/src/tokens/ERC20.sol";

/// @title Real Money Token
/// @dev This represents some _real_ money on battlechain which users would bridge back to mainnet,
///      this would be akin to USDC or WETH, depending on what the protocol puts up for bounty.
contract RealToken is ERC20 {
    constructor(uint256 supply) ERC20("Real Money Token", "REAL", 18) {
        _mint(msg.sender, supply);
    }
}
