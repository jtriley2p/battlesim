// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity 0.8.34;

import {ERC20} from "lib/solmate/src/tokens/ERC20.sol";
import {Owned} from "lib/solmate/src/auth/Owned.sol";

/// @title Dummy Token
/// @dev This represents "arcade" tokens on battlechain which users must cash out for real tokens.
///      This allows complex protocols use many tokens with different total supplies in a simpler
///      way.
contract DummyToken is ERC20, Owned {
    /// @notice Marks which addresses are in-protocol.
    mapping(address => bool) inProtocol;

    /// @notice Cashout address.
    address public immutable CASHOUT;

    constructor(
        string memory _name,
        string memory _symbol,
        uint8 _decimals,
        uint256 _supply,
        address _cashout
    ) Owned(msg.sender) ERC20(_name, _symbol, _decimals) {
        CASHOUT = _cashout;

        inProtocol[msg.sender] = true;

        _mint(msg.sender, _supply);
    }

    /// @notice Marks addresses as in-protocol.
    /// @param members Memebers to remove.
    function addToProtocol(address[] calldata members) public onlyOwner {
        for (uint256 i; i < members.length; i++) {
            address member = members[i];

            inProtocol[member] = true;
        }
    }

    /// @notice Marks addresses as out-of-protocol.
    /// @param members Memebers to remove.
    function removeFromProtocol(address[] calldata members) public onlyOwner {
        for (uint256 i; i < members.length; i++) {
            address member = members[i];

            inProtocol[member] = false;
        }
    }

    /// @notice Transfers tokens
    /// @dev If sender is not in-protocol, they must only transfer to cashout.
    function transfer(address receiver, uint256 amount) public override returns (bool) {
        if (!inProtocol[msg.sender]) {
            require(receiver == CASHOUT, "transfer unauthorized, use cashout box");
        }

        return super.transfer(receiver, amount);
    }


    /// @notice TransferFroms tokens
    /// @dev If sender is not in-protocol, they must only transfer to cashout.
    function transferFrom(address sender, address receiver, uint256 amount) public override returns (bool) {
        if (!inProtocol[sender]) {
            require(receiver == CASHOUT, "transfer unauthorized, use cashout box");
        }

        return super.transferFrom(sender, receiver, amount);
    }
}
