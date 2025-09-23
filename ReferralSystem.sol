//SPDX-License-Identifier: MIT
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

contract ReferralSystem is Ownable {

    // address to total claimed
    mapping ( address => uint256 ) public totalRewards;

    // referral structure
    struct Referrer {
        uint256 totalRewards;
        uint256 pendingRewards;
        address[] referrals;
    }

    // maps a referrer to a Referrer struct
    mapping ( address => Referrer ) public referrers;

    // maps a referred user to their referrer
    mapping ( address => address ) private referredBy;

    // Fee Receiver address
    address public feeReceiver;

    constructor(address _feeReceiver) {
        feeReceiver = _feeReceiver;
    }

    function setFeeReceiver(address _feeReceiver) external onlyOwner {
        require(_feeReceiver != address(0), "Invalid address");
        feeReceiver = _feeReceiver;
    }

    function getRefForUser(address user) external view returns (address) {
        return referredBy[user];
    }

    function setReferrer(address referrer, address user) external {
        require(msg.sender == feeReceiver, 'Only Fee Receiver');
        if (referrer == address(0) || user == address(0) || referrer == user) {
            return;
        }
        if (referredBy[user] == address(0)) {
            referredBy[user] = referrer;
            referrers[referrer].referrals.push(user);
        }
    }

    // function to add data to totalRewards
    function addRewards(address ref) external payable {
        require(msg.sender == feeReceiver, 'Only Fee Receiver');
        unchecked {
            referrers[ref].totalRewards += msg.value;
            referrers[ref].pendingRewards += msg.value;
        }
    }

    // claim referral rewards
    function claim() external {
        
        // fetch pending amount to claim
        uint256 amount = referrers[msg.sender].pendingRewards;
        require(amount > 0, 'No Rewards');
        
        // reset pending rewards
        referrers[msg.sender].pendingRewards = 0;

        // transfer rewards to user
        TransferHelper.safeTransferETH(msg.sender, amount);
    }

    // function to view rewards for a list of tokens for a user
    function rewardsFor(address[] calldata users) external view returns (uint256[] memory) {
        uint256[] memory rewards = new uint256[](users.length);
        for (uint256 i = 0; i < users.length; i++) {
            rewards[i] = totalRewards[users[i]];
        }
        return rewards;
    }

    function getReferredUsers(address referrer) external view returns (address[] memory) {
        return referrers[referrer].referrals;
    }

    function getNumReferredUsers(address referrer) external view returns (uint256) {
        return referrers[referrer].referrals.length;
    }

    function getTotalRewards(address referrer) external view returns (uint256) {
        return referrers[referrer].totalRewards;
    }

    function getPendingRewards(address referrer) external view returns (uint256) {
        return referrers[referrer].pendingRewards;
    }

    function getReferrerInfo(address referrer) external view returns (uint256 totalRewards_, uint256 pendingRewards_, address[] memory referrals) {
        return (referrers[referrer].totalRewards, referrers[referrer].pendingRewards, referrers[referrer].referrals);
    }

}