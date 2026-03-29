// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity 0.8.34;

import {UniswapV2Pair} from "script/mock/UniswapV2Pair.sol";

contract UniswapV2Factory {
    address feeToSetter;

    constructor(address _feeToSetter) {
        feeToSetter = _feeToSetter;
    }

    function createPair(address token0, address token1) public returns (address pair) {
        pair = address(new UniswapV2Pair(token0, token1));
    }
}
