/**
 *Submitted for verification at BscScan.com on 2025-07-28
*/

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

interface IV3Factory {
    function getPool(address tokenA, address tokenB, uint24 fee) external view returns (address pool);
}

interface IRouter {
    function factory() external view returns (address);
}

contract PoolScraper is Ownable {

    address public constant WETH = 0xbb4CdB9CBd36B01bD1cBaEBF2De08d9173bc095c;

    address[] public supported_quote_currencies;

    address[] public v2Routers;
    address[] public v3Routers;

    uint24[] public accepted_fees = [
        100,
        500,
        2500,
        10000
    ];

    constructor() {
        supported_quote_currencies.push(WETH); // BNB
        supported_quote_currencies.push(0x0E09FaBB73Bd3Ade0a17ECC321fD13a19e81cE82); // CAKE
        supported_quote_currencies.push(0x55d398326f99059fF775485246999027B3197955); // USDT
        supported_quote_currencies.push(0x8AC76a51cc950d9822D68b83fE1Ad97B32Cd580d); // USDC
        supported_quote_currencies.push(0x0782b6d8c4551B9760e74c0545a9bCD90bdc41E5); // LisUSD
        supported_quote_currencies.push(0xF4C8E32EaDEC4BFe97E0F595AdD0f4450a863a11); // Thena
        supported_quote_currencies.push(0x000Ae314E2A2172a039B26378814C252734f556A); // ASTER
        supported_quote_currencies.push(0x8d0D000Ee44948FC98c9B98A4FA4921476f08B0d); // USD1

        v2Routers.push(0x10ED43C718714eb63d5aA57B78B54704E256024E); // PancakeSwap V2
        v3Routers.push(0x13f4EA83D0bd40E75C8222255bc855a974568Dd4); // PancakeSwap V3

        v2Routers.push(0x4752ba5DBc23f44D87826276BF6Fd6b1C372aD24); // Uniswap V2
        v3Routers.push(0xB971eF87ede563556b2ED4b1C0b0019111Dd85d2); // Uniswap V3
    }

    function addSupportedQuoteCurrency(address currency) external onlyOwner {
        require(currency != address(0), "Invalid address");
        supported_quote_currencies.push(currency);
    }

    function addV2Router(address router) external onlyOwner {
        require(router != address(0), "Invalid address");
        v2Routers.push(router);
    }

    function addV3Router(address router) external onlyOwner {
        require(router != address(0), "Invalid address");
        v3Routers.push(router);
    }

    function scanForBNBPool(address token) external view returns (
        address pair,
        address router,
        uint256 amountOfBNBInPool,
        uint24 fee
    ) {

        // search V2 Pools
        for (uint i = 0; i < v2Routers.length; i++) {
            address factory = IRouter(v2Routers[i]).factory();
            address pair_ = IUniswapV2Factory(factory).getPair(token, WETH);
            if (pair_ != address(0)) {
                uint256 amount = IERC20(WETH).balanceOf(pair_);
                if (amount > amountOfBNBInPool) {
                    pair = pair_;
                    amountOfBNBInPool = amount;
                    router = v2Routers[i];
                    fee = 0; // V2 does not have fees
                }
            }            
        }

        // search V3 Pools
        for (uint i = 0; i < v3Routers.length; i++) {
            address factory = IRouter(v3Routers[i]).factory();
            for (uint k = 0; k < accepted_fees.length; k++) {

                address pair_ = IV3Factory(factory).getPool(token, WETH, accepted_fees[k]);
                if (pair_ != address(0)) {
                    uint256 amount = IERC20(WETH).balanceOf(pair_);
                    if (amount > amountOfBNBInPool) {
                        pair = pair_;
                        amountOfBNBInPool = amount;
                        router = v3Routers[i];
                        fee = accepted_fees[k];
                    }
                }
            }
        }
    }

    function maxScan(address token) external view returns (
        address pair,
        address router,
        address quoteCurrency,
        uint256 amountOfTokenInPool,
        uint24 fee
    ) {

        // search V2 Pools
        for (uint i = 0; i < v2Routers.length; i++) {
            address factory = IRouter(v2Routers[i]).factory();
            for (uint j = 0; j < supported_quote_currencies.length; j++) {

                address pair_ = IUniswapV2Factory(factory).getPair(token, supported_quote_currencies[j]);
                if (pair_ != address(0)) {
                    uint256 amount = IERC20(token).balanceOf(pair_);
                    if (amount > amountOfTokenInPool) {
                        pair = pair_;
                        amountOfTokenInPool = amount;
                        router = v2Routers[i];
                        quoteCurrency = supported_quote_currencies[j];
                        fee = 0; // V2 does not have fees
                    }
                }
            }
        }

        // search V3 Pools
        for (uint i = 0; i < v3Routers.length; i++) {
            address factory = IRouter(v3Routers[i]).factory();
            for (uint j = 0; j < supported_quote_currencies.length; j++) {
                for (uint k = 0; k < accepted_fees.length; k++) {

                    address pair_ = IV3Factory(factory).getPool(token, supported_quote_currencies[j], accepted_fees[k]);
                    if (pair_ != address(0)) {
                        uint256 amount = IERC20(token).balanceOf(pair_);
                        if (amount > amountOfTokenInPool) {
                            pair = pair_;
                            amountOfTokenInPool = amount;
                            router = v3Routers[i];
                            quoteCurrency = supported_quote_currencies[j];
                            fee = accepted_fees[k];
                        }
                    }
                }
            }
        }
    }

    function v2Scan(address token) external view returns (
        address[] memory pairs,
        address[] memory quoteCurrencies,
        uint256[] memory amountsOfTokenInPools
    ) {
        // This function would contain the logic to scan for V2 pairs
        // For now, we return empty arrays and the supported quote currencies
        uint256 len = v2Routers.length * supported_quote_currencies.length;

        pairs = new address[](len);
        quoteCurrencies = new address[](len);
        amountsOfTokenInPools = new uint256[](len);

        for (uint i = 0; i < v2Routers.length; i++) {
            address factory = IRouter(v2Routers[i]).factory();
            for (uint j = 0; j < supported_quote_currencies.length; j++) {
                uint256 index = i * supported_quote_currencies.length + j;

                address pair = IUniswapV2Factory(factory).getPair(token, supported_quote_currencies[j]);
                if (pair != address(0)) {
                    pairs[index] = pair;
                    quoteCurrencies[index] = supported_quote_currencies[j];
                    amountsOfTokenInPools[index] = IERC20(token).balanceOf(pair);
                } else {
                    quoteCurrencies[index] = supported_quote_currencies[j];
                }

            }
        }
    }

    function v3Scan(address token) external view returns (
        address[] memory pairs,
        address[] memory quoteCurrencies,
        uint256[] memory amountsOfTokenInPools,
        uint24[] memory fees
    ) {
        // This function would contain the logic to scan for V3 pairs
        // For now, we return empty arrays and the supported quote currencies
        uint256 num_fees = accepted_fees.length;
        uint256 len = v3Routers.length * supported_quote_currencies.length * num_fees;

        pairs = new address[](len);
        quoteCurrencies = new address[](len);
        amountsOfTokenInPools = new uint256[](len);
        fees = new uint24[](len);

        for (uint i = 0; i < v3Routers.length; i++) {
            address factory = IRouter(v3Routers[i]).factory();
            for (uint j = 0; j < supported_quote_currencies.length; j++) {
                for (uint k = 0; k < accepted_fees.length; k++) {

                    uint256 index = (i * supported_quote_currencies.length * num_fees) + (j * num_fees) + k;

                    address pair = IV3Factory(factory).getPool(token, supported_quote_currencies[j], accepted_fees[k]);
                    if (pair != address(0)) {
                        pairs[index] = pair;
                        quoteCurrencies[index] = supported_quote_currencies[j];
                        amountsOfTokenInPools[index] = IERC20(token).balanceOf(pair);
                        fees[index] = accepted_fees[k];
                    } else {
                        quoteCurrencies[index] = supported_quote_currencies[j];
                    }
                }
            }
        }

        return (pairs, quoteCurrencies, amountsOfTokenInPools, fees);
    }

}