// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {Test} from "forge-std/Test.sol";
import {Orbius} from "../src/Orbius.sol";

interface ICurveBuy {
    function buy(uint256 quoteIn, uint256 minTokensOut, address to) external payable returns (uint256);
}

interface IEscrowView {
    function balanceOf(address) external view returns (uint256);
}

/// Runs against Robinhood Chain: FORK_RPC=https://rpc.mainnet.chain.robinhood.com forge test --match-contract OrbiusFork -vv
contract OrbiusForkTest is Test {
    address constant PONS = 0x7eD598BcEf8bd9Edd8C97A195C6d13f40801EC7e;
    address constant ESCROW = 0xd3AFEB2a57f70eF218Aa82451c51B2fb0416Ac9e;
    address constant ZK = 0x94bAB9693Ba2f6358507eFfcbd372b0660AFfF9d;
    address constant USDG = 0x5fc5360D0400a0Fd4f2af552ADD042D716F1d168;
    address constant POOL = 0x52e65B17fB6E5BA00Ed806f37Afcd2DaA50271Ca;

    Orbius orb;
    address owner = address(0xA11CE);
    address alice = address(0xB0B);
    address bob = address(0xC0C);

    function setUp() public {
        string memory rpc = vm.envOr("FORK_RPC", string(""));
        if (bytes(rpc).length == 0) return;
        vm.createSelectFork(rpc);
        orb = new Orbius(PONS, ESCROW, ZK, POOL, owner);
        vm.prank(owner);
        orb.listMarket(16, "TSLA");
        vm.deal(alice, 1 ether);
        vm.deal(bob, 5 ether);
    }

    function test_fork_launch_trade_claim_deposit() public {
        if (address(orb) == address(0)) return;
        Orbius.LaunchArgs memory a;
        a.name = "Orbius Fork Test";
        a.symbol = "OFT";
        a.logo = "https://orbius.pw/brand/mark-256.png";
        a.description = "fork test";
        vm.prank(alice);
        (address token, address curve) = orb.launch{value: 0.0005 ether}(a, 16, false);
        assertTrue(token != address(0) && curve != address(0));
        emit log_named_address("token", token);

        // someone trades the coin: 1% creator tax accrues to Orbius on the curve
        vm.prank(bob);
        uint256 amt = vm.envOr("BUY_WEI", uint256(0.5 ether));
        uint256 wait = vm.envOr("WAIT_S", uint256(0));
        vm.warp(block.timestamp + wait);
        vm.roll(block.number + wait * 4);
        ICurveBuy(curve).buy{value: amt}(amt, 0, bob);

        address[] memory list = new address[](1);
        list[0] = token;
        uint256 claimed = orb.claim(list);
        emit log_named_uint("claimed wei", claimed);
        assertGt(claimed, 0);
        assertEq(IEscrowView(ESCROW).balanceOf(address(orb)), 0);
        assertEq(address(orb).balance, claimed);

        uint256 zkUsdgBefore = IEscrowView(USDG).balanceOf(ZK);
        vm.prank(owner);
        (uint256 out, uint256 dep) = orb.swapAndDeposit(claimed, 1);
        emit log_named_uint("usdg out (6 dp)", out);
        emit log_named_uint("usd per eth", out * 1e18 / claimed / 1e6);
        assertEq(dep, out);
        assertEq(IEscrowView(USDG).balanceOf(ZK) - zkUsdgBefore, out);
        assertEq(address(orb).balance, 0);
        assertEq(IEscrowView(USDG).balanceOf(address(orb)), 0);
    }
}
