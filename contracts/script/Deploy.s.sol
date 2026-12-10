// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {Script, console2} from "forge-std/Script.sol";
import {Orbius} from "../src/Orbius.sol";

/// Deploys Orbius on Robinhood Chain and lists every market the site offers. Owner = the deployer.
contract Deploy is Script {
    address constant PONS = 0x7eD598BcEf8bd9Edd8C97A195C6d13f40801EC7e;
    address constant ESCROW = 0xd3AFEB2a57f70eF218Aa82451c51B2fb0416Ac9e;
    address constant ZK = 0x94bAB9693Ba2f6358507eFfcbd372b0660AFfF9d;
    address constant POOL = 0x52e65B17fB6E5BA00Ed806f37Afcd2DaA50271Ca; // Uniswap v3 WETH/USDG 0.01%

    function run() external {
        uint16[33] memory ids = [
            uint16(16), 15, 1, 0, 26, 25, 10, 12, 14, 11, 13, 18, 42, 4108, 3, 2, 40, 41, 4114,
            31, 29, 24, 4110, 23, 34, 30, 46, 17, 4118, 19, 6, 4, 44
        ];
        string[33] memory syms = [
            "TSLA", "NVDA", "BTC", "ETH", "SPY", "QQQ", "AAPL", "GOOGL", "MSFT", "AMZN", "META", "SPCX", "OPENAI",
            "ANT", "SOL", "HYPE", "XAU", "XAG", "WTI", "MU", "AMD", "CRCL", "SNDK", "COIN", "PLTR", "INTC", "TSM",
            "ORCL", "MSTR", "BABA", "XRP", "ZEC", "PONS"
        ];
        uint16[] memory m = new uint16[](33);
        string[] memory s = new string[](33);
        for (uint256 i = 0; i < 33; ++i) {
            m[i] = ids[i];
            s[i] = syms[i];
        }
        vm.startBroadcast();
        Orbius orb = new Orbius(PONS, ESCROW, ZK, POOL, msg.sender);
        orb.listMarkets(m, s);
        vm.stopBroadcast();
        console2.log("ORBIUS", address(orb));
    }
}
