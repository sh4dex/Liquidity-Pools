// SPDX-License-Identifier: MIT

pragma solidity 0.8.33;

interface IV2Factory {

    /**
     * 
     * @param tokenA  amount of A given by liquidity swap
     * @param tokenB  amount of B by liquidity swap
     */
    function getPair(address tokenA, address tokenB) external view returns (address pair);
}