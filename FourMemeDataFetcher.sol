/**
 *Submitted for verification at BscScan.com on 2025-07-28
*/

// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

interface IERC20 {

    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function decimals() external view returns (uint8);
    function totalSupply() external view returns (uint256);
    function balanceOf(address user) external view returns (uint256);
}

interface IFourMemeHelper {
    /**
    Get information about the token.
    
    - `token`: The address of your token
    - Returns:
        - `version`: The TokenManager version. If version returns 1, you should call V1 TokenManager methods for trading. If version returns 2, call V2
        - `tokenManager`: The address of the token manager which manages your token. We recommend using this address to call the TokenManager-related interfaces and parameters, replacing the hardcoded TokenManager addresses
        - `quote`: The address of the quote token of your token. If quote returns address 0, it means the token is traded by BNB. otherwise traded by BEP20
        - `lastPrice`: The last price of your token
        - `tradingFeeRate`: The trading fee rate of your token. The actual usage of the fee rate should be the return value divided by 10,000
        - `minTradingFee`: The amount of minimum trading fee
        - `launchTime`: Launch time of the token
        - `offers`: Amount of tokens that are not sold
        - `maxOffers`: Maximum amount of tokens that could be sold before creating Pancake pair
        - `funds`: Amount of paid BNB or BEP20 received
        - `maxFunds`: Maximum amount of paid BNB or BEP20 that could be received
        - `liquidityAdded`: True if the Pancake pair has been created
    */
    function getTokenInfo(address token) external view returns (
        uint256 version, 
        address tokenManager, 
        address quote, 
        uint256 lastPrice, 
        uint256 tradingFeeRate, 
        uint256 minTradingFee, 
        uint256 launchTime, 
        uint256 offers, 
        uint256 maxOffers, 
        uint256 funds, 
        uint256 maxFunds, 
        bool liquidityAdded
    );
}

contract FourMemeDataFetcher {

    IFourMemeHelper private constant helper = IFourMemeHelper(0xF251F83e40a78868FcfA3FA4599Dad6494E46034);

    struct EssentialTokenInfo {
        address quoteToken; // The address of the quote token of your token. If quote returns address 0, it means the token is traded by BNB. otherwise traded by BEP20
        uint256 lastPrice; // The last price of your token
        uint256 tradingFeeRate; // The trading fee rate of your token. The actual usage of the fee rate should be the return value divided by 10,000
        uint256 offers;
        uint256 maxOffers; // Maximum amount of tokens that could be sold before creating Pancake pair
        uint256 funds; // Amount of paid BNB or BEP20 received
        uint256 maxFunds; // Maximum amount of paid BNB or BEP20 that could be received
        uint256 totalSupply;
        bool liquidityAdded;
    }


    function getEssentialTokenInfo(address token) public view returns (EssentialTokenInfo memory) {
        address _token = token;
        EssentialTokenInfo memory data;
        (, , data.quoteToken, data.lastPrice, data.tradingFeeRate, , , data.offers, data.maxOffers, data.funds, data.maxFunds, data.liquidityAdded) = helper.getTokenInfo(_token);
        data.totalSupply = IERC20(_token).totalSupply();
        return data;
    }

    function batchEssentialTokenInfo(address[] calldata tokens) external view returns (EssentialTokenInfo[] memory data) {
        uint len = tokens.length;
        data = new EssentialTokenInfo[](len);
        for (uint i = 0; i < len;) {
            data[i] = getEssentialTokenInfo(tokens[i]);
            unchecked { ++i; }
        }
    }

}