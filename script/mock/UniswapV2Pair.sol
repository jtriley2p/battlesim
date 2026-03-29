// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity 0.8.34;

contract UniswapV2Pair {
    address public token0;
    address public token1;

    constructor(address _token0, address _token1) {
        token0 = _token0;
        token1 = _token1;
    }

    // -- mock contract
}
