// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {Test} from "forge-std/Test.sol";
import {Orbius, IPonsFactory} from "../src/Orbius.sol";

contract MockEscrow {
    mapping(address => uint256) public balanceOf;

    function credit(address to) external payable {
        balanceOf[to] += msg.value;
    }

    function claim() external {
        uint256 b = balanceOf[msg.sender];
        require(b > 0, "nothing");
        balanceOf[msg.sender] = 0;
        (bool ok,) = msg.sender.call{value: b}("");
        require(ok, "send");
    }
}

contract MockCurve {
    MockEscrow public escrow;
    address public recipient;
    uint256 public pending;
    bool public broken;

    constructor(MockEscrow e, address r) {
        escrow = e;
        recipient = r;
    }

    function accrue() external payable {
        pending += msg.value;
    }

    function breakIt() external {
        broken = true;
    }

    function sweepFees(uint256) external {
        require(!broken, "graduated");
        require(msg.sender == recipient, "not recipient");
        uint256 p = pending;
        pending = 0;
        if (p > 0) escrow.credit{value: p}(recipient);
    }
}

contract MockToken {}

contract MockPons {
    MockEscrow public escrow;
    uint256 public launchFee = 0.0005 ether;
    string public lastDescription;
    string public lastX;
    string public lastWebsite;
    uint16 public lastTax;
    address public lastRecipient;
    bool public lastBuyback;

    constructor(MockEscrow e) {
        escrow = e;
    }

    function launchToken(IPonsFactory.LaunchParams calldata p, uint256, address) external payable returns (address token, address curve) {
        require(msg.value == launchFee, "fee");
        lastDescription = p.description;
        lastX = p.socials.twitter;
        lastWebsite = p.socials.website;
        lastTax = p.creatorTaxBps;
        lastRecipient = p.creatorFeeRecipient;
        lastBuyback = p.buybackEnabled;
        token = address(new MockToken());
        curve = address(new MockCurve(escrow, p.creatorFeeRecipient));
    }
}

contract MockUsdg {
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    function mint(address to, uint256 a) external {
        balanceOf[to] += a;
    }

    function approve(address s, uint256 a) external returns (bool) {
        allowance[msg.sender][s] = a;
        return true;
    }

    function transferFrom(address f, address t, uint256 a) external returns (bool) {
        allowance[f][msg.sender] -= a;
        balanceOf[f] -= a;
        balanceOf[t] += a;
        return true;
    }
}

contract MockWeth {
    mapping(address => uint256) public balanceOf;

    function deposit() external payable {
        balanceOf[msg.sender] += msg.value;
    }

    function approve(address, uint256) external pure returns (bool) {
        return true;
    }

    function transfer(address to, uint256 a) external returns (bool) {
        balanceOf[msg.sender] -= a;
        balanceOf[to] += a;
        return true;
    }
}

interface ICallback {
    function uniswapV3SwapCallback(int256, int256, bytes calldata) external;
}

contract MockPool {
    address public token0;
    address public token1;
    uint256 public usdgPerEth = 1480e6; // USDG (6 decimals) per 1 ETH

    constructor(address w, address u) {
        token0 = w;
        token1 = u;
    }

    function setPrice(uint256 p) external {
        usdgPerEth = p;
    }

    function swap(address recipient, bool zeroForOne, int256 amountSpecified, uint160, bytes calldata data) external returns (int256, int256) {
        require(zeroForOne && amountSpecified > 0, "dir");
        uint256 inAmt = uint256(amountSpecified);
        uint256 out = (inAmt * usdgPerEth) / 1e18;
        MockUsdg(token1).mint(recipient, out);
        uint256 before = MockWeth(token0).balanceOf(address(this));
        ICallback(msg.sender).uniswapV3SwapCallback(int256(inAmt), -int256(out), data);
        require(MockWeth(token0).balanceOf(address(this)) - before == inAmt, "unpaid");
        return (int256(inAmt), -int256(out));
    }
}

contract MockLighter {
    MockUsdg public usdg;
    struct Dep {
        address to;
        uint16 asset;
        uint8 route;
        uint256 amount;
    }
    Dep[] public deps;
    address public keyOwner;
    bytes public lastKey;

    constructor(MockUsdg u) {
        usdg = u;
    }

    function deposit(address to, uint16 asset, uint8 route, uint256 amount) external payable {
        if (asset == 1) {
            require(msg.value == amount, "value");
            require(amount % 1e10 == 0 && amount >= 1e15, "tick");
        } else {
            require(msg.value == 0, "no eth");
            usdg.transferFrom(msg.sender, address(this), amount);
        }
        deps.push(Dep(to, asset, route, amount));
    }

    function changePubKey(uint48, uint8, bytes calldata k) external {
        keyOwner = msg.sender;
        lastKey = k;
    }

    function depCount() external view returns (uint256) {
        return deps.length;
    }
}

contract OrbiusTest is Test {
    MockEscrow escrow;
    MockPons pons;
    MockUsdg usdg;
    MockLighter lighter;
    MockWeth weth;
    MockPool pool;
    Orbius orb;
    address owner = address(0xA11CE);
    address alice = address(0xB0B);

    function setUp() public {
        escrow = new MockEscrow();
        pons = new MockPons(escrow);
        usdg = new MockUsdg();
        lighter = new MockLighter(usdg);
        weth = new MockWeth();
        pool = new MockPool(address(weth), address(usdg));
        orb = new Orbius(address(pons), address(escrow), address(lighter), address(pool), owner);
        vm.prank(owner);
        orb.listMarket(16, "TSLA");
        vm.deal(alice, 1 ether);
    }

    function _args(string memory name, string memory sym) internal pure returns (Orbius.LaunchArgs memory a) {
        a.name = name;
        a.symbol = sym;
        a.logo = "https://orbius.pw/u/x.webp";
        a.description = "short tesla with every trade";
        a.x = "https://x.com/someone";
    }

    function _launch() internal returns (address token, address curve) {
        vm.prank(alice);
        (token, curve) = orb.launch{value: 0.0005 ether}(_args("Tesla Short", "TSHORT"), 16, false);
    }

    function test_launch_sets_recipient_tax_and_tag() public {
        (address token, address curve) = _launch();
        assertEq(pons.lastRecipient(), address(orb));
        assertEq(pons.lastTax(), 100);
        assertFalse(pons.lastBuyback());
        assertEq(pons.lastDescription(), "[orbius:short:TSLA:3x] short tesla with every trade");
        assertEq(pons.lastWebsite(), "https://orbius.pw");
        assertEq(pons.lastX(), "https://x.com/someone");
        (address c, address creator, uint16 market, bool long,,) = orb.coins(token);
        assertEq(c, curve);
        assertEq(creator, alice);
        assertEq(market, 16);
        assertFalse(long);
        assertEq(orb.coinCount(), 1);
        assertEq(orb.launchCount(), 1);
    }

    function test_launch_rejects_unlisted_market_wrong_fee_and_pause() public {
        vm.startPrank(alice);
        vm.expectRevert(Orbius.MarketNotListed.selector);
        orb.launch{value: 0.0005 ether}(_args("A", "A"), 99, true);
        vm.expectRevert(abi.encodeWithSelector(Orbius.WrongFee.selector, 0.0005 ether));
        orb.launch{value: 0.001 ether}(_args("A", "A"), 16, true);
        vm.expectRevert(Orbius.BadInput.selector);
        orb.launch{value: 0.0005 ether}(_args("", "A"), 16, true);
        vm.stopPrank();
        vm.prank(owner);
        orb.setLaunchesPaused(true);
        vm.prank(alice);
        vm.expectRevert(Orbius.Paused.selector);
        orb.launch{value: 0.0005 ether}(_args("A", "A"), 16, true);
    }

    function test_claim_then_swap_and_deposit() public {
        (address t1, address c1) = _launch();
        (address t2, address c2) = _launch();
        MockCurve(c1).accrue{value: 0.003 ether}();
        MockCurve(c2).accrue{value: 0.002 ether}();
        address[] memory list = new address[](2);
        list[0] = t1;
        list[1] = t2;
        uint256 claimed = orb.claim(list);
        assertEq(claimed, 0.005 ether);
        assertEq(address(orb).balance, 0.005 ether);
        (,,,,, uint128 cl1) = orb.coins(t1);
        assertEq(cl1, 0.003 ether);
        vm.prank(owner);
        (uint256 out, uint256 dep) = orb.swapAndDeposit(0.005 ether, 7e6);
        assertEq(out, 7.4e6);
        assertEq(dep, 7.4e6);
        assertEq(address(orb).balance, 0);
        (address to, uint16 asset, uint8 route, uint256 amount) = lighter.deps(0);
        assertEq(to, address(orb));
        assertEq(asset, 3);
        assertEq(route, 0);
        assertEq(amount, 7.4e6);
        assertEq(orb.totalSwapped(), 0.005 ether);
        assertEq(orb.totalDeposited(), 7.4e6);
    }

    function test_swap_slippage_and_keeper_gate() public {
        vm.deal(address(orb), 0.01 ether);
        vm.prank(alice);
        vm.expectRevert(Orbius.NotKeeper.selector);
        orb.swapAndDeposit(0.01 ether, 1);
        vm.prank(owner);
        vm.expectRevert(abi.encodeWithSelector(Orbius.Slippage.selector, 14.8e6, 15e6));
        orb.swapAndDeposit(0.01 ether, 15e6);
        vm.prank(owner);
        vm.expectRevert(Orbius.BadInput.selector);
        orb.swapAndDeposit(0.02 ether, 1);
        vm.prank(owner);
        orb.setKeeper(alice);
        vm.prank(alice);
        orb.swapAndDeposit(0.01 ether, 14e6);
        assertEq(lighter.depCount(), 1);
    }

    function test_callback_only_from_pool_during_swap() public {
        vm.expectRevert(Orbius.BadInput.selector);
        orb.uniswapV3SwapCallback(1, 0, "");
        vm.prank(address(pool));
        vm.expectRevert(Orbius.BadInput.selector);
        orb.uniswapV3SwapCallback(1, 0, "");
    }

    function test_broken_curve_is_skipped() public {
        (address t1, address c1) = _launch();
        (address t2, address c2) = _launch();
        MockCurve(c1).accrue{value: 0.002 ether}();
        MockCurve(c2).accrue{value: 0.002 ether}();
        MockCurve(c1).breakIt();
        address[] memory list = new address[](2);
        list[0] = t1;
        list[1] = t2;
        uint256 got = orb.claim(list);
        assertEq(got, 0.002 ether);
        assertEq(address(orb).balance, 0.002 ether);
    }

    function test_small_usdg_not_deposited() public {
        usdg.mint(address(orb), 0.5e6);
        vm.expectRevert(Orbius.NothingToDeposit.selector);
        orb.depositUsdg();
    }

    function test_unknown_coin_reverts() public {
        address[] memory list = new address[](1);
        list[0] = address(0xdead);
        vm.expectRevert(Orbius.UnknownCoin.selector);
        orb.claim(list);
    }

    function test_usdg_goes_back_to_lighter_perp() public {
        usdg.mint(address(orb), 25e6);
        uint256 a = orb.depositUsdg();
        assertEq(a, 25e6);
        (address to, uint16 asset, uint8 route, uint256 amount) = lighter.deps(0);
        assertEq(to, address(orb));
        assertEq(asset, 3);
        assertEq(route, 0);
        assertEq(amount, 25e6);
        assertEq(usdg.balanceOf(address(orb)), 0);
    }

    function test_owner_only() public {
        vm.startPrank(alice);
        vm.expectRevert(Orbius.NotOwner.selector);
        orb.setApiKey(1, 3, hex"01");
        vm.expectRevert(Orbius.NotOwner.selector);
        orb.listMarket(1, "BTC");
        vm.expectRevert(Orbius.NotOwner.selector);
        orb.setLaunchesPaused(true);
        vm.expectRevert(Orbius.NotOwner.selector);
        orb.offerOwnership(alice);
        vm.stopPrank();
        vm.prank(owner);
        orb.setApiKey(7, 3, hex"abcd");
        assertEq(lighter.keyOwner(), address(orb));
    }

    function test_two_step_ownership() public {
        vm.prank(owner);
        orb.offerOwnership(alice);
        assertEq(orb.owner(), owner);
        vm.prank(alice);
        orb.acceptOwnership();
        assertEq(orb.owner(), alice);
        assertEq(orb.pendingOwner(), address(0));
    }

    function test_list_markets_batch_and_page() public {
        uint16[] memory ids = new uint16[](2);
        string[] memory syms = new string[](2);
        ids[0] = 1;
        syms[0] = "BTC";
        ids[1] = 0;
        syms[1] = "ETH";
        vm.prank(owner);
        orb.listMarkets(ids, syms);
        assertEq(orb.marketSymbol(1), "BTC");
        assertEq(orb.marketSymbol(0), "ETH");
        _launch();
        _launch();
        _launch();
        (address[] memory tokens,) = orb.coinsPage(1, 10);
        assertEq(tokens.length, 2);
        (tokens,) = orb.coinsPage(5, 10);
        assertEq(tokens.length, 0);
    }

    function test_no_way_out_but_lighter() public {
        // value leaves only as WETH into the pool (USDG back to Orbius) and USDG into Orbius's own Lighter account
        vm.deal(address(orb), 1 ether);
        vm.prank(owner);
        orb.swapAndDeposit(1 ether, 1);
        (address to,,,) = lighter.deps(0);
        assertEq(to, address(orb));
        assertEq(address(orb).balance, 0);
        assertEq(usdg.balanceOf(address(orb)), 0);
        assertEq(orb.keeper(), owner);
    }
}
