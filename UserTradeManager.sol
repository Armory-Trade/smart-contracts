// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import "./Ownable.sol";

interface IUserTradeManager {
    function logUserTrade(
        address user,
        address token,
        int256 amountTokenIn,
        int256 amountBNBIn
    ) external;
}

contract UserTradeManager is IUserTradeManager, Ownable {

    mapping ( address => bool ) public isApprovedTradeManager;

    event UserTrade(
        address indexed user,
        address token,
        int256 amountTokenIn,
        int256 amountBNBIn
    );

    modifier onlyTradeManager() {
        require(isApprovedTradeManager[msg.sender], 'Not Approved');
        _;
    }

    function setIsApprovedTradeManager(address newManager, bool isApproved) external onlyOwner {
        isApprovedTradeManager[newManager] = isApproved;
    }

    function logUserTrade(
        address user,
        address token,
        int256 amountTokenIn,
        int256 amountBNBIn
    ) external override onlyTradeManager {
        emit UserTrade(user, token, amountTokenIn, amountBNBIn);
    }
}