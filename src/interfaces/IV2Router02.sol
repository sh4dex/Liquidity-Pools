// SPDX-License-Identifier: MIT

pragma solidity 0.8.33;

/**
 * @title IV2Router02
 * @notice Minimal interface for the Uniswap V2 Router02, exposing only the functions
 *         used by SwapApp. Full reference:
 *         https://docs.uniswap.org/contracts/v2/reference/smart-contracts/router-02
 */
interface IV2Router02 {
    /**
     * @notice Swaps an exact amount of input tokens for as many output tokens as possible.
     * @param amountIn    Exact amount of input tokens to send.
     * @param amountOutMin Minimum amount of output tokens that must be received; reverts otherwise.
     * @param path        Ordered array of token addresses. `path.length` must be >= 2.
     *                    A pool must exist and have liquidity for each consecutive pair.
     * @param to          Recipient of the output tokens.
     * @param deadline    Unix timestamp (seconds) after which the transaction reverts.
     * @return amounts    Array of amounts for each hop; `amounts[0]` == `amountIn`,
     *                    `amounts[last]` is the final output amount.
     */
    function swapExactTokensForTokens(
        uint256 amountIn,
        uint256 amountOutMin,
        address[] calldata path,
        address to,
        uint256 deadline
    ) external returns (uint256[] memory amounts);

    /**
     * @notice Adds liquidity to an ERC-20/ERC-20 pool. Creates the pool if it does not exist.
     * @dev The caller must hold both tokens and have approved this router to spend them.
     *      The router deposits the optimal ratio; any surplus above `amountAMin`/`amountBMin`
     *      is returned to the caller.
     * @param tokenA        Address of the first token.
     * @param tokenB        Address of the second token.
     * @param amountADesired Desired amount of `tokenA` to deposit.
     * @param amountBDesired Desired amount of `tokenB` to deposit.
     * @param amountAMin    Minimum amount of `tokenA` that must be deposited; reverts otherwise.
     * @param amountBMin    Minimum amount of `tokenB` that must be deposited; reverts otherwise.
     * @param to            Recipient of the LP tokens.
     * @param deadline      Unix timestamp (seconds) after which the transaction reverts.
     * @return amountA      Actual amount of `tokenA` deposited into the pool.
     * @return amountB      Actual amount of `tokenB` deposited into the pool.
     * @return liquidity    Amount of LP tokens minted and sent to `to`.
     */
    function addLiquidity(
        address tokenA,
        address tokenB,
        uint amountADesired,
        uint amountBDesired,
        uint amountAMin,
        uint amountBMin,
        address to,
        uint deadline
    ) external returns (uint amountA, uint amountB, uint liquidity);


    /**
     * @param tokenA  a
     * @param tokenB  a
     * @param liquidity a 
     * @param amountAMin  a
     * @param amountBMin  a
     * @param to  a
     * @param deadline  a
     * @return amountA a
     * @return amountB a
     */
    function removeLiquidity(
        address tokenA,
        address tokenB,
        uint liquidity,
        uint amountAMin,
        uint amountBMin,
        address to,
        uint deadline
    ) external returns (uint amountA, uint amountB);

    /**
     * @return factory address
     */
    function factory() external pure returns (address);

}