// SPDX-License-Identifier: Unlicense
pragma solidity 0.8.28;

interface IFourMemeRouter { // 0x5c952063c7fc8610FFDB798152D69F0B9550762b
    
    /// @notice If the user wants to buy a specific amount of BNB worth of tokens for msg.sender.
    /// MAY HAVE TO MANUALLY CONVERT INTO WBNB FIRST
    /// @param token Token address
    /// @param funds Amount of BNB
    /// @param minAmount Minimum amount of tokens to be purchased if the price changes
    function buyTokenAMAP(address token, uint256 funds, uint256 minAmount) external;

    /// @notice If the user wants to sell a specific amount of tokens for msg.sender.
    /// @param token Token address
    /// @param amount Amount of tokens to be sold
    function sellToken(address token, uint256 amount) external;
}

interface IERC20 {
    function balanceOf(address account) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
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

interface IWBNB {
    function deposit() external payable;
}

/**
 * TODO:
 *  WE NEED TO BE WHITELISTED AS A ROUTER ORIGIN BY FOUR MEME SO WE CAN TAKE OUR OWN FEE EASILY
 */
contract FourMemeAdapter {

    address public constant WBNB = 0xbb4CdB9CBd36B01bD1cBaEBF2De08d9173bc095c; // Wrapped BNB address

    function _swapFourMeme(
        address router,
        uint256 amountIn,
        uint256 amountOutMin,
        address[] calldata path,
        address to,
        uint256 deadline
    ) internal returns (uint256 received) {

        if (path[0] == WBNB) {

            // convert to wbnb first
            IWBNB(WBNB).deposit{value: amountIn}();
            TransferHelper.safeApprove(WBNB, router, amountIn);

            uint256 balanceBefore = IERC20(path[path.length - 1]).balanceOf(to);

            // swapping bnb to another asset
            IFourMemeRouter(router).buyTokenAMAP(path[1], amountIn, amountOutMin);

            uint256 balanceAfter = IERC20(path[path.length - 1]).balanceOf(to);
            received = balanceAfter - balanceBefore;

        } else {
            // swapping another asset
            // approve token for the router
            TransferHelper.safeApprove(path[0], router, amountIn);

            uint256 balanceBefore = address(this).balance;

            // swapping for bnb -- TODO: CHANGE THIS BECAUSE WE NEED TO BE WHITELISTED
            IFourMemeRouter(router).sellToken(path[1], amountIn);

            received = address(to).balance - balanceBefore;
        }
    }
}