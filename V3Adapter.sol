// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

/// @title Router token swapping functionality
/// @notice Functions for swapping tokens via PancakeSwap V3
interface IV3SwapRouter {
    struct ExactInputSingleParams {
        address tokenIn;
        address tokenOut;
        uint24 fee;
        address recipient;
        uint256 amountIn;
        uint256 amountOutMinimum;
        uint160 sqrtPriceLimitX96;
    }

    /// @notice Swaps `amountIn` of one token for as much as possible of another token
    /// @dev Setting `amountIn` to 0 will cause the contract to look up its own balance,
    /// and swap the entire amount, enabling contracts to send tokens before calling this function.
    /// @param params The parameters necessary for the swap, encoded as `ExactInputSingleParams` in calldata
    /// @return amountOut The amount of the received token
    function exactInputSingle(ExactInputSingleParams calldata params) external payable returns (uint256 amountOut);

    struct ExactInputParams {
        bytes path;
        address recipient;
        uint256 amountIn;
        uint256 amountOutMinimum;
    }

    /// @notice Swaps `amountIn` of one token for as much as possible of another along the specified path
    /// @dev Setting `amountIn` to 0 will cause the contract to look up its own balance,
    /// and swap the entire amount, enabling contracts to send tokens before calling this function.
    /// @param params The parameters necessary for the multi-hop swap, encoded as `ExactInputParams` in calldata
    /// @return amountOut The amount of the received token
    function exactInput(ExactInputParams calldata params) external payable returns (uint256 amountOut);

    struct ExactOutputSingleParams {
        address tokenIn;
        address tokenOut;
        uint24 fee;
        address recipient;
        uint256 amountOut;
        uint256 amountInMaximum;
        uint160 sqrtPriceLimitX96;
    }

    /// @notice Swaps as little as possible of one token for `amountOut` of another token
    /// that may remain in the router after the swap.
    /// @param params The parameters necessary for the swap, encoded as `ExactOutputSingleParams` in calldata
    /// @return amountIn The amount of the input token
    function exactOutputSingle(ExactOutputSingleParams calldata params) external payable returns (uint256 amountIn);

    struct ExactOutputParams {
        bytes path;
        address recipient;
        uint256 amountOut;
        uint256 amountInMaximum;
    }

    /// @notice Swaps as little as possible of one token for `amountOut` of another along the specified path (reversed)
    /// that may remain in the router after the swap.
    /// @param params The parameters necessary for the multi-hop swap, encoded as `ExactOutputParams` in calldata
    /// @return amountIn The amount of the input token
    function exactOutput(ExactOutputParams calldata params) external payable returns (uint256 amountIn);
}

interface IWBNB {
    function withdraw(uint256 amount) external;
    function balanceOf(address account) external view returns (uint256);
}

contract V3Adapter {
    IWBNB public constant WBNB = IWBNB(0xbb4CdB9CBd36B01bD1cBaEBF2De08d9173bc095c);

    /// @notice Buys a token using ETH (WETH).
    function _buyV3WithETH(
        address router,
        uint eth,
        uint amountOutMin,
        address[] calldata path,
        uint24 fee,
        uint deadline
    ) internal returns (uint256 amountOut) {

        uint256 balanceBefore = IERC20(path[path.length - 1]).balanceOf(address(this));

        ISwapRouter(router).exactInputSingle{value: eth}(
            ISwapRouter.ExactInputSingleParams({
                tokenIn: path[0], // WETH/WBNB is the input token for a buy
                tokenOut: path[1],
                fee: fee,
                recipient: address(this),
                deadline: deadline,
                amountIn: eth,
                amountOutMinimum: amountOutMin,
                limitSqrtPrice: 0 // The router will handle the rest
            })
        );

        uint256 balanceAfter = IERC20(path[path.length - 1]).balanceOf(address(this));
        amountOut = balanceAfter - balanceBefore;
    }

    /// @notice Sells a token for ETH (WETH).
    function _sellV3ForETH(
        address router,
        uint amountIn,
        uint amountOutMin,
        address[] calldata path,
        uint24 fee,
        uint deadline
    ) internal returns (uint256 amountOut) {

        // approve token for the router
        TransferHelper.safeApprove(path[0], router, amountIn);

        // balance before
        uint256 balanceBefore = address(this).balance;

        // call swap on swap router
        ISwapRouter(router).exactInputSingle(
            ISwapRouter.ExactInputSingleParams({
                tokenIn: path[0],
                tokenOut: path[1], // WETH/WBNB is the output token for a sell
                fee: fee,
                recipient: address(this), // The adapter receives the WETH to unwrap
                deadline: deadline,
                amountIn: amountIn,
                amountOutMinimum: amountOutMin,
                limitSqrtPrice: 0 // The router will handle the rest
            })
        );

        // unwrap WBNB into APE if the router does not do it for us
        uint256 wbnbBalance = WBNB.balanceOf(address(this));
        if (wbnbBalance > 0) {
            WBNB.withdraw(wbnbBalance);
        }

        // balance after
        amountOut = address(this).balance - balanceBefore;
    }

    /// @notice Sells a token for ETH (WETH).
    // function _swapV3(
    //     address router,
    //     uint amountIn,
    //     uint amountOutMin,
    //     address[] calldata path,
    //     uint24 fee,
    //     uint deadline
    // ) internal returns (uint256 amountOut) {

    //     // approve token for the router
    //     TransferHelper.safeApprove(path[0], router, amountIn);

    //     uint256 balanceBefore = path[path.length - 1] == address(WBNB) 
    //         ? address(this).balance 
    //         : IERC20(path[path.length - 1]).balanceOf(address(this));

    //     // call swap on swap router
    //     ISwapRouter(router).exactInputSingle(
    //         ISwapRouter.ExactInputSingleParams({
    //             tokenIn: path[0],
    //             tokenOut: path[1], // WETH/WBNB is the output token for a sell
    //             fee: fee,
    //             recipient: address(this), // The adapter receives the WETH to unwrap
    //             deadline: deadline,
    //             amountIn: amountIn,
    //             amountOutMinimum: amountOutMin,
    //             limitSqrtPrice: 0 // The router will handle the rest
    //         })
    //     );

    //     // unwrap WBNB into APE if the router does not do it for us
    //     uint256 wbnbBalance = WBNB.balanceOf(address(this));
    //     if (wbnbBalance > 0) {
    //         WBNB.withdraw(wbnbBalance);
    //     }

    //     uint256 balanceAfter = path[path.length - 1] == address(WBNB) 
    //         ? address(this).balance 
    //         : IERC20(path[path.length - 1]).balanceOf(address(this));

    //     amountOut = balanceAfter - balanceBefore;
    // }



    /// @notice Swap a token either to ETH or from ETH
    function _swapV3(
        address router,
        uint amountIn,
        uint amountOutMin,
        address[] calldata path,
        uint24 fee,
        uint deadline
    ) internal returns (uint256 amountOut) {

        uint256 balanceBefore;
        address outputToken = path[path.length - 1];
        if (outputToken == address(WBNB)) {
            balanceBefore = address(this).balance;
        } else {
            balanceBefore = IERC20(outputToken).balanceOf(address(this));
        }

        if (path[0] == address(WBNB)) {
            // swap passing in value
            ISwapRouter(router).exactInputSingle{value: amountIn}(
                ISwapRouter.ExactInputSingleParams({
                    tokenIn: path[0], // WETH/WBNB is the input token for a buy
                    tokenOut: path[1],
                    fee: fee,
                    recipient: address(this),
                    deadline: deadline,
                    amountIn: amountIn,
                    amountOutMinimum: amountOutMin,
                    limitSqrtPrice: 0 // The router will handle the rest
                })
            );
        } else {

            // approve token for the router
            TransferHelper.safeApprove(path[0], router, amountIn);

            // call swap on swap router
            ISwapRouter(router).exactInputSingle(
                ISwapRouter.ExactInputSingleParams({
                    tokenIn: path[0],
                    tokenOut: path[1], // WETH/WBNB is the output token for a sell
                    fee: fee,
                    recipient: address(this), // The adapter receives the WETH to unwrap
                    deadline: deadline,
                    amountIn: amountIn,
                    amountOutMinimum: amountOutMin,
                    limitSqrtPrice: 0 // The router will handle the rest
                })
            );
        }

        // unwrap WBNB into APE if the router does not do it for us
        uint256 wbnbBalance = WBNB.balanceOf(address(this));
        if (wbnbBalance > 0) {
            WBNB.withdraw(wbnbBalance);
        }

        if (outputToken == address(WBNB)) {
            amountOut = address(this).balance - balanceBefore;
        } else {
            amountOut = IERC20(outputToken).balanceOf(address(this)) - balanceBefore;
        }
    }

}