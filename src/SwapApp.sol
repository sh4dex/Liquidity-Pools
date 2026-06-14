// SPDX-License-Identifier: MIT

pragma solidity 0.8.33;

import {IV2Router02} from "./interfaces/IV2Router02.sol";
import {IERC20} from "../lib/openzeppelin-contracts/contracts/token/ERC20/IERC20.sol";
import {IV2Factory} from "./interfaces/IV2Factory.sol";
import {SafeERC20} from "../lib/openzeppelin-contracts/contracts/token/ERC20/utils/SafeERC20.sol";

/**
 * @title SwapApp
 * @notice Wrapper around a Uniswap V2-compatible router that provides two user-facing
 *         operations: token-to-token swaps and single-token liquidity provision.
 * @dev Uses OpenZeppelin's SafeERC20 to guard against non-standard ERC-20 implementations
 *      (e.g. tokens that return `false` instead of reverting on failure).
 *      The contract never holds funds between calls; tokens are transferred in and the
 *      router output is sent directly to `msg.sender`.
 */
contract SwapApp {

    //TODO: fees, add fee for contract owner & eth functions

    using SafeERC20 for IERC20;

    /// @notice Address of the deployed Uniswap V2 Router02 used for all swaps and liquidity operations.
    address public V2router02Address;
    address public V2factoryAddress;
    address Token1;
    address Token2;

    event RemovedLiquidity(
        uint256 amountA, address tokenA, uint256 amountB, address tokenB
    );

    /**
     * @notice Emitted after a successful token swap via `swapTokens`.
     * @param tokenIn  Address of the token sent into the swap.
     * @param tokenOut Address of the token received from the swap.
     * @param amountIn Exact amount of `tokenIn` provided.
     * @param amountOut Actual amount of `tokenOut` received (>= `amountOutMin`).
     * @param to Recipient of the `tokenOut` tokens.
     */
    event SwapTokens(
        address indexed tokenIn, address indexed tokenOut, uint256 indexed amountIn, uint256 amountOut, address to
    );

    /**
     * @notice Emitted after liquidity is successfully added to a Uniswap V2 pool.
     * @param tokenA   Address of the first token deposited.
     * @param amountA  Actual amount of `tokenA` added to the pool.
     * @param tokenB   Address of the second token deposited.
     * @param amountB  Actual amount of `tokenB` added to the pool.
     * @param lpTokensProvided LP tokens minted and sent to the caller.
     */
    event AddLiquidity(
        address indexed tokenA, uint amountA, address indexed tokenB, uint amountB, uint lpTokensProvided
    );

    /**
     * @notice Deploys the SwapApp and records the router and token pair addresses.
     * @param v2Router02Address_ Address of the Uniswap V2 Router02 on the target network.
     * @param token1_            Address of Token A in the managed liquidity pair.
     * @param token2_            Address of Token B in the managed liquidity pair.
     */
    constructor(address v2Router02Address_, address token1_, address token2_) {
        V2router02Address = v2Router02Address_;
        V2factoryAddress = IV2Router02(V2router02Address).factory();
        Token1 = token1_;
        Token2 = token2_;
    }

    /**
     * @notice Swaps an exact amount of an input token for as many output tokens as possible,
     *         following the route described by `path_`.
     * @dev Pulls `amountIn_` of `path_[0]` from the caller, approves the router, and forwards
     *      the swap. Output tokens are sent directly to the caller by the router.
     *      `path_` must have at least two elements; intermediate hops are supported.
     * @param amountIn_     Exact amount of the input token (`path_[0]`) to sell.
     * @param amountOutMin_ Minimum amount of the output token (`path_[last]`) to accept.
     *                      The transaction reverts if the router cannot meet this minimum.
     * @param path_         Ordered array of token addresses defining the swap route.
     *                      Each consecutive pair must have an existing pool with liquidity.
     * @param deadline_     Unix timestamp (seconds) after which the transaction will revert
     *                      if not yet executed. Use `block.timestamp + <seconds>` for relative deadlines.
     * @return swappedTokens Actual amount of the output token received.
     */
    function swapTokens(uint256 amountIn_, uint256 amountOutMin_, address to_, address[] memory path_, uint256 deadline_)
        public
        payable
    returns (uint256 swappedTokens)
    {
        IERC20(path_[0]).safeTransferFrom(msg.sender, address(this), amountIn_);
        IERC20(path_[0]).approve(V2router02Address, amountIn_);
        uint256[] memory amountOuts = IV2Router02(V2router02Address)
            .swapExactTokensForTokens(amountIn_, amountOutMin_, path_, to_, deadline_);

        emit SwapTokens(path_[0], path_[path_.length - 1], amountIn_, amountOuts[amountOuts.length - 1], msg.sender);

        return amountOuts[amountOuts.length - 1];
    }

    /**
     * @notice Allows a user to add liquidity to the Token1/Token2 pool by providing only Token1.
     * @dev Internally this function performs two steps:
     *      1. Splits `amountIn_` in half and swaps half of Token1 into Token2 via `swapTokens`.
     *      2. Adds both halves as liquidity to the Token1/Token2 Uniswap V2 pool.
     *      The caller must have approved this contract to spend at least `amountIn_ / 2` of Token1
     *      before calling (the other half is transferred inside `swapTokens`).
     *      LP tokens are minted directly to the caller.
     * @param amountIn_     Total amount of Token1 the caller wants to deploy as liquidity.
     *                      Half is kept as Token1; half is swapped for Token2.
     * @param amountOutMin_ Minimum amount of Token2 to receive from the internal swap.
     *                      Swap route for the internal Token1 → Token2 swap (passed to `swapTokens`).
     * @param amountAMin_   Minimum amount of Token1 that must be deposited into the pool (slippage guard).
     * @param amountBMin_   Minimum amount of Token2 that must be deposited into the pool (slippage guard).
     * @param deadline_     Unix timestamp after which both the swap and the liquidity addition revert.
     */
    function addLiquidityJustWithOneToken(
        uint256 amountIn_,
        uint256 amountOutMin_,
        address[] memory path_,
        uint amountAMin_,
        uint amountBMin_,
        uint deadline_
    ) external returns(uint) {
        uint256 swap_amount = amountIn_ / 2;
        IERC20(Token1).safeTransferFrom(msg.sender, address(this), swap_amount);
        uint256 swapped_amount = swapTokens(swap_amount, amountOutMin_, address(this), path_, deadline_);
        IERC20(Token1).approve(V2router02Address, swap_amount);
        IERC20(Token2).approve(V2router02Address, swapped_amount);
        (uint amountA, uint amountB, uint lpTokenAmount) = IV2Router02(V2router02Address).addLiquidity(Token1, Token2, swap_amount, swapped_amount, amountAMin_, amountBMin_, msg.sender, deadline_);
        emit AddLiquidity(Token1, amountA, Token2, amountB, lpTokenAmount);
        return lpTokenAmount;
    }

    /**
     * 
     * @param deadline_ a
     * @param amountAMin_ a
     * @param amountBMin_ a
     * @param lpTokensAmount_ a
     */
    function removeLiquidity(uint256 deadline_, uint amountAMin_, uint amountBMin_, uint lpTokensAmount_, address to_)  external{
        address lpTokenAddress = IV2Factory(V2factoryAddress).getPair(Token1, Token2); 
        IERC20(lpTokenAddress).approve(V2router02Address, lpTokensAmount_);
        (uint amountA, uint amountB) = IV2Router02(V2router02Address).removeLiquidity(Token1, Token2, lpTokensAmount_, amountAMin_, amountBMin_, to_, deadline_);
        emit RemovedLiquidity(amountA, Token1, amountB, Token2);
    }
}