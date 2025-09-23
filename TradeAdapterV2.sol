// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

/**
 * @title Owner
 * @dev Set & change owner
 */
contract Ownable {

    address private owner;
    
    // event for EVM logging
    event OwnerSet(address indexed oldOwner, address indexed newOwner);
    
    // modifier to check if caller is owner
    modifier onlyOwner() {
        // If the first argument of 'require' evaluates to 'false', execution terminates and all
        // changes to the state and to Ether balances are reverted.
        // This used to consume all gas in old EVM versions, but not anymore.
        // It is often a good idea to use 'require' to check if functions are called correctly.
        // As a second argument, you can also provide an explanation about what went wrong.
        require(msg.sender == owner, "Caller is not owner");
        _;
    }
    
    /**
     * @dev Set contract deployer as owner
     */
    constructor() {
        owner = msg.sender; // 'msg.sender' is sender of current call, contract deployer for a constructor
        emit OwnerSet(address(0), owner);
    }

    /**
     * @dev Change owner
     * @param newOwner address of new owner
     */
    function changeOwner(address newOwner) public onlyOwner {
        emit OwnerSet(owner, newOwner);
        owner = newOwner;
    }

    /**
     * @dev Return owner address 
     * @return address of owner
     */
    function getOwner() external view returns (address) {
        return owner;
    }
}

// helper methods for interacting with ERC20 tokens and sending ETH that do not consistently return true/false
library TransferHelper {
    function safeApprove(
        address token,
        address to,
        uint256 value
    ) internal {
        // bytes4(keccak256(bytes('approve(address,uint256)')));
        (bool success, bytes memory data) = token.call(abi.encodeWithSelector(0x095ea7b3, to, value));
        require(
            success && (data.length == 0 || abi.decode(data, (bool))),
            'TransferHelper::safeApprove: approve failed'
        );
    }

    function safeTransfer(
        address token,
        address to,
        uint256 value
    ) internal {
        // bytes4(keccak256(bytes('transfer(address,uint256)')));
        (bool success, bytes memory data) = token.call(abi.encodeWithSelector(0xa9059cbb, to, value));
        require(
            success && (data.length == 0 || abi.decode(data, (bool))),
            'TransferHelper::safeTransfer: transfer failed'
        );
    }

    function safeTransferFrom(
        address token,
        address from,
        address to,
        uint256 value
    ) internal {
        // bytes4(keccak256(bytes('transferFrom(address,address,uint256)')));
        (bool success, bytes memory data) = token.call(abi.encodeWithSelector(0x23b872dd, from, to, value));
        require(
            success && (data.length == 0 || abi.decode(data, (bool))),
            'TransferHelper::transferFrom: transferFrom failed'
        );
    }

    function safeTransferETH(address to, uint256 value) internal {
        (bool success, ) = to.call{value: value}(new bytes(0));
        require(success, 'TransferHelper::safeTransferETH: ETH transfer failed');
    }
}

interface IERC20 {

    function totalSupply() external view returns (uint256);
    
    function symbol() external view returns(string memory);
    
    function name() external view returns(string memory);

    /**
     * @dev Returns the amount of tokens owned by `account`.
     */
    function balanceOf(address account) external view returns (uint256);
    
    /**
     * @dev Returns the number of decimal places
     */
    function decimals() external view returns (uint8);

    /**
     * @dev Moves `amount` tokens from the caller's account to `recipient`.
     *
     * Returns a boolean value indicating whether the operation succeeded.
     *
     * Emits a {Transfer} event.
     */
    function transfer(address recipient, uint256 amount) external returns (bool);

    /**
     * @dev Returns the remaining number of tokens that `spender` will be
     * allowed to spend on behalf of `owner` through {transferFrom}. This is
     * zero by default.
     *
     * This value changes when {approve} or {transferFrom} are called.
     */
    function allowance(address owner, address spender) external view returns (uint256);

    /**
     * @dev Sets `amount` as the allowance of `spender` over the caller's tokens.
     *
     * Returns a boolean value indicating whether the operation succeeded.
     *
     * IMPORTANT: Beware that changing an allowance with this method brings the risk
     * that someone may use both the old and the new allowance by unfortunate
     * transaction ordering. One possible solution to mitigate this race
     * condition is to first reduce the spender's allowance to 0 and set the
     * desired value afterwards:
     * https://github.com/ethereum/EIPs/issues/20#issuecomment-263524729
     *
     * Emits an {Approval} event.
     */
    function approve(address spender, uint256 amount) external returns (bool);

    /**
     * @dev Moves `amount` tokens from `sender` to `recipient` using the
     * allowance mechanism. `amount` is then deducted from the caller's
     * allowance.
     *
     * Returns a boolean value indicating whether the operation succeeded.
     *
     * Emits a {Transfer} event.
     */
    function transferFrom(address sender, address recipient, uint256 amount) external returns (bool);

    /**
     * @dev Emitted when `value` tokens are moved from one account (`from`) to
     * another (`to`).
     *
     * Note that `value` may be zero.
     */
    event Transfer(address indexed from, address indexed to, uint256 value);

    /**
     * @dev Emitted when the allowance of a `spender` for an `owner` is set by
     * a call to {approve}. `value` is the new allowance.
     */
    event Approval(address indexed owner, address indexed spender, uint256 value);
}

/// @title Router token swapping functionality
/// @notice Functions for swapping tokens via PancakeSwap V3
interface ISwapRouter {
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
    function deposit() external payable;
}

contract V3Adapter {
    IWBNB private constant WBNB = IWBNB(0xbb4CdB9CBd36B01bD1cBaEBF2De08d9173bc095c);

    /// @notice Buys a token using ETH (WETH).
    function _buyV3WithETH(
        address router,
        uint eth,
        uint amountOutMin,
        address[] calldata path,
        uint24 fee
    ) internal returns (uint256 amountOut) {

        uint256 balanceBefore = IERC20(path[path.length - 1]).balanceOf(address(this));

        ISwapRouter(router).exactInputSingle{value: eth}(
            ISwapRouter.ExactInputSingleParams({
                tokenIn: path[0], // WETH/WBNB is the input token for a buy
                tokenOut: path[1],
                fee: fee,
                recipient: address(this),
                amountIn: eth,
                amountOutMinimum: amountOutMin,
                sqrtPriceLimitX96: 0 // The router will handle the rest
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
        uint24 fee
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
                amountIn: amountIn,
                amountOutMinimum: amountOutMin,
                sqrtPriceLimitX96: 0 // The router will handle the rest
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

    /// @notice Swap a token either to ETH or from ETH
    function _swapV3(
        address router,
        uint amountIn,
        uint amountOutMin,
        address[] memory path,
        uint24 fee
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
                    amountIn: amountIn,
                    amountOutMinimum: amountOutMin,
                    sqrtPriceLimitX96: 0 // The router will handle the rest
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
                    amountIn: amountIn,
                    amountOutMinimum: amountOutMin,
                    sqrtPriceLimitX96: 0 // The router will handle the rest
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

interface IUniswapV2Router01 {
    function factory() external pure returns (address);
    function WETH() external pure returns (address);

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
    function addLiquidityETH(
        address token,
        uint amountTokenDesired,
        uint amountTokenMin,
        uint amountETHMin,
        address to,
        uint deadline
    ) external payable returns (uint amountToken, uint amountETH, uint liquidity);
    function removeLiquidity(
        address tokenA,
        address tokenB,
        uint liquidity,
        uint amountAMin,
        uint amountBMin,
        address to,
        uint deadline
    ) external returns (uint amountA, uint amountB);
    function removeLiquidityETH(
        address token,
        uint liquidity,
        uint amountTokenMin,
        uint amountETHMin,
        address to,
        uint deadline
    ) external returns (uint amountToken, uint amountETH);
    function removeLiquidityWithPermit(
        address tokenA,
        address tokenB,
        uint liquidity,
        uint amountAMin,
        uint amountBMin,
        address to,
        uint deadline,
        bool approveMax, uint8 v, bytes32 r, bytes32 s
    ) external returns (uint amountA, uint amountB);
    function removeLiquidityETHWithPermit(
        address token,
        uint liquidity,
        uint amountTokenMin,
        uint amountETHMin,
        address to,
        uint deadline,
        bool approveMax, uint8 v, bytes32 r, bytes32 s
    ) external returns (uint amountToken, uint amountETH);
    function swapExactTokensForTokens(
        uint amountIn,
        uint amountOutMin,
        address[] calldata path,
        address to,
        uint deadline
    ) external returns (uint[] memory amounts);
    function swapTokensForExactTokens(
        uint amountOut,
        uint amountInMax,
        address[] calldata path,
        address to,
        uint deadline
    ) external returns (uint[] memory amounts);
    function swapExactETHForTokens(uint amountOutMin, address[] calldata path, address to, uint deadline)
    external
    payable
    returns (uint[] memory amounts);
    function swapTokensForExactETH(uint amountOut, uint amountInMax, address[] calldata path, address to, uint deadline)
    external
    returns (uint[] memory amounts);
    function swapExactTokensForETH(uint amountIn, uint amountOutMin, address[] calldata path, address to, uint deadline)
    external
    returns (uint[] memory amounts);
    function swapETHForExactTokens(uint amountOut, address[] calldata path, address to, uint deadline)
    external
    payable
    returns (uint[] memory amounts);

    function quote(uint amountA, uint reserveA, uint reserveB) external pure returns (uint amountB);
    function getAmountOut(uint amountIn, uint reserveIn, uint reserveOut) external pure returns (uint amountOut);
    function getAmountIn(uint amountOut, uint reserveIn, uint reserveOut) external pure returns (uint amountIn);
    function getAmountsOut(uint amountIn, address[] calldata path) external view returns (uint[] memory amounts);
    function getAmountsIn(uint amountOut, address[] calldata path) external view returns (uint[] memory amounts);
}

interface IUniswapV2Router02 is IUniswapV2Router01 {
    function removeLiquidityETHSupportingFeeOnTransferTokens(
        address token,
        uint liquidity,
        uint amountTokenMin,
        uint amountETHMin,
        address to,
        uint deadline
    ) external returns (uint amountETH);
    function removeLiquidityETHWithPermitSupportingFeeOnTransferTokens(
        address token,
        uint liquidity,
        uint amountTokenMin,
        uint amountETHMin,
        address to,
        uint deadline,
        bool approveMax, uint8 v, bytes32 r, bytes32 s
    ) external returns (uint amountETH);

    function swapExactTokensForTokensSupportingFeeOnTransferTokens(
        uint amountIn,
        uint amountOutMin,
        address[] calldata path,
        address to,
        uint deadline
    ) external;
    function swapExactETHForTokensSupportingFeeOnTransferTokens(
        uint amountOutMin,
        address[] calldata path,
        address to,
        uint deadline
    ) external payable;
    function swapExactTokensForETHSupportingFeeOnTransferTokens(
        uint amountIn,
        uint amountOutMin,
        address[] calldata path,
        address to,
        uint deadline
    ) external;
}

interface IUniswapV2Factory {
    event PairCreated(address indexed token0, address indexed token1, address pair, uint);

    function feeTo() external view returns (address);
    function feeToSetter() external view returns (address);

    function getPair(address tokenA, address tokenB) external view returns (address pair);
    function allPairs(uint) external view returns (address pair);
    function allPairsLength() external view returns (uint);

    function createPair(address tokenA, address tokenB) external returns (address pair);

    function setFeeTo(address) external;
    function setFeeToSetter(address) external;
}

contract V2Adapter {

    address private constant WBNB = 0xbb4CdB9CBd36B01bD1cBaEBF2De08d9173bc095c;

    function _swapV2(
        address router,
        uint256 amountIn,
        uint256 amountOutMin,
        address[] memory path,
        uint256 deadline
    ) internal returns (uint256 received) {

        if (path[0] == WBNB) {

            uint256 balanceBefore = IERC20(path[path.length - 1]).balanceOf(address(this));

            // swapping bnb to another asset
            IUniswapV2Router02(router).swapExactETHForTokensSupportingFeeOnTransferTokens{
                value: amountIn
            }(amountOutMin, path, address(this), deadline);

            uint256 balanceAfter = IERC20(path[path.length - 1]).balanceOf(address(this));
            received = balanceAfter - balanceBefore;

        } else {
            // swapping another asset
            // approve token for the router
            TransferHelper.safeApprove(path[0], router, amountIn);

            if (path[path.length - 1] == WBNB) {

                uint256 balanceBefore = address(this).balance;

                // swapping for bnb
                IUniswapV2Router02(router).swapExactTokensForETHSupportingFeeOnTransferTokens(
                    amountIn, amountOutMin, path, address(this), deadline
                );

                received = address(this).balance - balanceBefore;
            } else {

                uint256 balanceBefore = IERC20(path[path.length - 1]).balanceOf(address(this));
                // swapping tokens for tokens
                IUniswapV2Router02(router).swapExactTokensForTokensSupportingFeeOnTransferTokens(
                    amountIn, amountOutMin, path, address(this), deadline
                );
                uint256 balanceAfter = IERC20(path[path.length - 1]).balanceOf(address(this));
                received = balanceAfter - balanceBefore;
            }
        }
    }
}

interface IFeeRecipient {
    function takeFee(address ref, address player) external payable;
}

interface IUserTradeManager {
    function logUserTrade(
        address user,
        address token,
        int256 amountTokenIn,
        int256 amountBNBIn
    ) external;
}

interface IFourMemeRouter { // 0x5c952063c7fc8610FFDB798152D69F0B9550762b
    
    /// @notice If the user wants to buy a specific amount of BNB worth of tokens for msg.sender.
    /// MAY HAVE TO MANUALLY CONVERT INTO WBNB FIRST
    /// @param token Token address
    /// @param funds Amount of BNB
    /// @param minAmount Minimum amount of tokens to be purchased if the price changes
    function buyTokenAMAP(address token, address to, uint256 funds, uint256 minAmount) external;

    /// @notice If the user wants to sell tokens with a third-party fee recipient.
    /// - Before calling `sellToken`, the token owner has to approve first `ERC20.approve(tokenManager, amount)`.
    /// @param origin The platform from which the request is sent. Pass 0 if not applicable.
    /// @param token The address of the token to be sold.
    /// @param from The address of the token owner(tx.orgin == from).
    /// @param amount The amount of tokens to be sold.
    /// @param minFunds The minimum amount of funds to be received after the sale.
    /// @param feeRate The router's fee rate. 100 means 1%, and 10 means 0.1%. (MAX 5%)
    /// @param feeRecipient The address that will receive the fee.
    function sellToken(uint256 origin, address token, address from, uint256 amount, uint256 minFunds, uint256 feeRate, address feeRecipient) external;
}

contract FourMemeAdapter {

    address private constant WBNB = 0xbb4CdB9CBd36B01bD1cBaEBF2De08d9173bc095c; // Wrapped BNB address

    function _swapFourMeme(
        address router,
        uint256 amountIn,
        uint256 amountOutMin,
        address[] memory path,
        address to,
        address feeRecipient
    ) internal returns (uint256 received) {

        if (path[0] == WBNB) {

            // convert to wbnb first
            IWBNB(WBNB).deposit{value: amountIn}();
            TransferHelper.safeApprove(WBNB, router, amountIn);

            uint256 balanceBefore = IERC20(path[path.length - 1]).balanceOf(to);

            // swapping bnb to another asset
            IFourMemeRouter(router).buyTokenAMAP(path[1], to, amountIn, amountOutMin);

            uint256 balanceAfter = IERC20(path[path.length - 1]).balanceOf(to);
            received = balanceAfter - balanceBefore;

        } else {
            // swapping another asset
            // approve token for the router
            // NOTE: We need the user to approve the token for the router
            // TransferHelper.safeApprove(path[0], router, amountIn);

            uint256 balanceBefore = address(this).balance;

            // swapping for bnb
            IFourMemeRouter(router).sellToken(0, path[1], msg.sender, amountIn, amountOutMin, 200, feeRecipient);

            received = address(this).balance - balanceBefore;
        }
    }
}

contract TradeAdapter is V3Adapter, V2Adapter, FourMemeAdapter, Ownable {

    address public constant WBNB = 0xbb4CdB9CBd36B01bD1cBaEBF2De08d9173bc095c;

    // maps a router address to its type
    mapping ( address => uint8 ) public adapterType;

    // fee recipient contract
    IFeeRecipient public feeRecipient;

    // trade manager
    IUserTradeManager public tradeManager;

    // fee amount in basis points
    uint256 public feeAmount = 75; // 0.75%
    uint256 private constant FEE_DENOMINATOR = 10_000;

    constructor(address _tradeManager, address _feeRecipient) {
        tradeManager = IUserTradeManager(_tradeManager);
        feeRecipient = IFeeRecipient(_feeRecipient);
    }

    function setAdapterType(address router, uint8 adapter) external onlyOwner {
        adapterType[router] = adapter;
    }

    function setFeeRecipient(IFeeRecipient newRecipient) external onlyOwner {
        feeRecipient = newRecipient;
    }

    function setTradeManager(IUserTradeManager newManager) external onlyOwner {
        tradeManager = newManager;
    }

    function setFeeAmount(uint256 newFee) external onlyOwner {
        feeAmount = newFee;
    }

    function buyWithETH(
        address router,
        uint amountOutMin,
        address[] calldata path,
        uint24 fee,
        uint deadline,
        address ref
    ) external payable {
        require(path[0] == WBNB, "Path must start with WBNB");

        // bake referral stuff into here as well
        uint256 amountToTrade = _handleFee(msg.value, ref);
        uint256 received;

        if (adapterType[router] == 2) {
            received = _swapV2(router, amountToTrade, amountOutMin, path, deadline);
        } else if (adapterType[router] == 3) {
            received = _buyV3WithETH(router, amountToTrade, amountOutMin, path, fee);
        } else if (adapterType[router] == 4) {
            received = _swapFourMeme(router, amountToTrade, amountOutMin, path, msg.sender, address(feeRecipient));
        } else {
            revert("Unsupported router");
        }

        // transfer the received tokens to the user - if not a four meme router
        if (adapterType[router] != 4) {
            TransferHelper.safeTransfer(path[path.length - 1], msg.sender, received);
        }

        // log event
        tradeManager.logUserTrade(msg.sender, path[path.length - 1], int256(received), int256(-1) * int256(msg.value));
    }

    function sellFourMemeForETH(
        address router,
        uint amountIn,
        uint amountOutMin,
        address[] calldata path,
        address ref
    ) external {
        require(path[0] != WBNB, "Cannot sell WBNB directly");
        require(path[path.length - 1] == WBNB, 'Must Sell For BNB');

        // swap tokens for bnb
        _swapFourMeme(router, amountIn, amountOutMin, path, msg.sender, address(feeRecipient));

        // handle fees and send bnb to user
        uint256 amountToSend = _handleFee(address(this).balance, ref);
        TransferHelper.safeTransferETH(msg.sender, amountToSend);

        // log event
        tradeManager.logUserTrade(msg.sender, path[0], int256(-1) * int256(amountIn), int256(amountToSend));
    }

    function sellForETH(
        address router,
        uint amountIn,
        uint amountOutMin,
        address[] calldata path,
        uint24 fee,
        uint deadline,
        address ref
    ) external {
        require(path[0] != WBNB, "Cannot sell WBNB directly");
        require(path[path.length - 1] == WBNB, 'Must Sell For BNB');

        uint256 received;
        if (adapterType[router] != 4) {
            received = _transferIn(path[0], amountIn);
        } else {
            received = amountIn;
        }

        if (adapterType[router] == 2) {
            _swapV2(router, received, amountOutMin, path, deadline);
        } else if (adapterType[router] == 3) {
            _sellV3ForETH(router, received, amountOutMin, path, fee);
        } else if (adapterType[router] == 4) {
            _swapFourMeme(router, received, amountOutMin, path, msg.sender, address(feeRecipient));
        } else {
            revert("Unsupported router");
        }

        // handle fees and send bnb to user
        uint256 amountToSend = _handleFee(address(this).balance, ref);
        TransferHelper.safeTransferETH(msg.sender, amountToSend);

        // log event
        tradeManager.logUserTrade(msg.sender, path[0], int256(-1) * int256(amountIn), int256(amountToSend));
    }

    function multiSwapToETH(
        address[] calldata routers,
        uint amountIn,
        uint amountOutMin,
        address[] calldata path,
        uint24[] calldata fees,
        uint deadline,
        address ref
    ) external {
        require(path[path.length - 1] == WBNB, "Path must end with WBNB");
        require(path[0] != WBNB, "Path must not start with WBNB");

        // transfer in the first token
        uint256 received;
        if (adapterType[routers[0]] != 4) {
            received = _transferIn(path[0], amountIn);
        } else {
            received = amountIn;
        }

        uint len = routers.length;
        for (uint i = 0; i < len;) {

            address[] memory subPath = new address[](2);
            subPath[0] = path[i];
            subPath[1] = path[i + 1];

            address router = routers[i];

            uint256 amountOut = i == len - 1 ? amountOutMin : 0;

            if (adapterType[router] == 2) {
                received = _swapV2(router, received, amountOut, subPath, deadline);
            } else if (adapterType[router] == 3) {
                received = _swapV3(router, received, amountOut, subPath, fees[i]);
            } else if (adapterType[router] == 4) {
                received = _swapFourMeme(router, received, amountOut, subPath, msg.sender, address(feeRecipient));
            } else {
                revert("Unsupported router");
            }

            unchecked { ++i; }
        }

        // handle fees
        uint256 amountToSend = _handleFee(address(this).balance, ref);
        TransferHelper.safeTransferETH(msg.sender, amountToSend);

        // log trade
        tradeManager.logUserTrade(msg.sender, path[0], int256(-1) * int256(amountIn), int256(amountToSend));
    }

    function multiSwapFromETH(
        address[] calldata routers,
        uint amountOutMin,
        address[] calldata path,
        uint24[] calldata fees,
        uint deadline,
        address ref
    ) external payable {
        require(path[path.length - 1] != WBNB, "Path must end with WBNB");
        require(path[0] == WBNB, "Path must not start with WBNB");

        // transfer in the first token
        uint256 received = _handleFee(msg.value, ref);

        uint len = routers.length;
        for (uint i = 0; i < len;) {

            address[] memory subPath = new address[](2);
            subPath[0] = path[i];
            subPath[1] = path[i + 1];

            uint256 amountOut = i == len - 1 ? amountOutMin : 0;

            if (adapterType[routers[i]] == 2) {
                received = _swapV2(routers[i], received, amountOut, subPath, deadline);
            } else if (adapterType[routers[i]] == 3) {
                received = _swapV3(routers[i], received, amountOut, subPath, fees[i]);
            } else if (adapterType[routers[i]] == 4) {
                received = _swapFourMeme(routers[i], received, amountOut, subPath, msg.sender, address(feeRecipient));
            } else {
                revert("Unsupported router");
            }

            unchecked { ++i; }
        }

        // send user the received tokens
        if (adapterType[routers[routers.length - 1]] != 4) {
            TransferHelper.safeTransfer(path[path.length - 1], msg.sender, received);
        }
        
        // log event
        tradeManager.logUserTrade(msg.sender, path[path.length - 1], int256(received), int256(-1) * int256(msg.value));
    }

    function _handleFee(uint256 amount, address ref) internal returns (uint256) {
        // if fee recipient is set, take the fee
        if (address(feeRecipient) != address(0)) {
            // calculate referral cut
            uint256 feeCut = ( amount * feeAmount ) / FEE_DENOMINATOR;
            if (feeCut > 0) {
                feeRecipient.takeFee{value: feeCut}(ref, msg.sender);
            }
            return amount - feeCut;
        }
        return amount;
    }

    function _transferIn(address token, uint256 amount) internal returns (uint256 received) {
        require(
            IERC20(token).balanceOf(msg.sender) >= amount,
            'Insufficient Balance'
        );
        require(
            IERC20(token).allowance(msg.sender, address(this)) >= amount,
            'Insufficient Allowance'
        );
        uint256 balanceBefore = IERC20(token).balanceOf(address(this));
        TransferHelper.safeTransferFrom(token, msg.sender, address(this), amount);
        uint256 balanceAfter = IERC20(token).balanceOf(address(this));
        require(balanceAfter > balanceBefore, 'Zero Received');
        unchecked {
            received = balanceAfter - balanceBefore;
        }
    }

    receive() external payable {}
}