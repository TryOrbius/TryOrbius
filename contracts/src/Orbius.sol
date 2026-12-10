// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

/// @notice Pons launch factory on Robinhood Chain (bonding-curve launches).
interface IPonsFactory {
    struct Socials {
        string telegram;
        string twitter;
        string discord;
        string website;
        string extra;
    }
    struct LaunchParams {
        string name;
        string symbol;
        string logo;
        string description;
        Socials socials;
        address creatorFeeRecipient;
        uint16 creatorTaxBps;
        bool buybackEnabled;
        bytes32 expectedEconomics;
        bytes32 salt;
    }
    function launchFee() external view returns (uint256);
    function launchToken(LaunchParams calldata params, uint256 launchConfigId, address pairToken)
        external
        payable
        returns (address token, address curve);
}

/// @notice A Pons bonding curve. Only the coin's fee recipient (or deployer) may sweep its fees into the escrow.
interface IPonsCurve {
    function sweepFees(uint256 minBuybackTokensOut) external;
}

/// @notice Pons fee escrow: sweeps credit the recipient, claim() pays the caller its whole balance in ETH.
interface IPonsEscrow {
    function balanceOf(address account) external view returns (uint256);
    function claim() external;
}

/// @notice Robinhood Lighter's L1 contract on Robinhood Chain.
interface IZkLighter {
    function deposit(address to, uint16 assetIndex, uint8 routeType, uint256 amount) external payable;
    function changePubKey(uint48 accountIndex, uint8 apiKeyIndex, bytes calldata pubKey) external;
}

interface IERC20Min {
    function balanceOf(address) external view returns (uint256);
    function approve(address, uint256) external returns (bool);
    function transfer(address, uint256) external returns (bool);
}

interface IWETH is IERC20Min {
    function deposit() external payable;
}

/// @notice The Uniswap v3 WETH/USDG pool on Robinhood Chain (token0 = WETH, token1 = USDG).
interface IUniV3Pool {
    function token0() external view returns (address);
    function token1() external view returns (address);
    function swap(address recipient, bool zeroForOne, int256 amountSpecified, uint160 sqrtPriceLimitX96, bytes calldata data)
        external
        returns (int256 amount0, int256 amount1);
}

/// @title Orbius
/// @notice Launch a coin on Pons and pick a perp. Orbius is every coin's creator-fee recipient: fees are swept per coin,
///         paid out of the Pons escrow to this contract, swapped for USDG in the Uniswap v3 WETH/USDG pool on
///         Robinhood Chain, and deposited into this contract's own Robinhood Lighter account, where the keeper posts
///         them as margin on the coin's market and side at 3x.
/// @dev    There is no withdraw function. The only ways value leaves this contract are the swap (ETH in, USDG back to
///         this contract) and deposits into its own Lighter account. Lighter sends every withdrawal back to the
///         account's L1 address (this contract), and moving funds to another Lighter account needs an L1 ECDSA
///         signature, which a contract cannot produce. The owner can list markets, pause new launches, set the keeper
///         and set the Lighter API key that trades the account.
contract Orbius {
    // ---------------------------------------------------------------- constants
    uint16 public constant CREATOR_TAX_BPS = 100; // 1% creator fee on every trade, all of it for the coin's perp
    uint8 public constant LEVERAGE = 3;
    uint16 public constant USDG_ASSET = 3; // Lighter asset index of USDG
    uint8 public constant ROUTE_PERP = 0;
    uint256 public constant MIN_USDG_DEPOSIT = 1e6; // Lighter's minimum USDG deposit (1 USDG)
    uint256 public constant MAX_DESCRIPTION = 400;
    uint160 internal constant MIN_SQRT_RATIO_PLUS_ONE = 4295128740;

    IPonsFactory public immutable pons;
    IPonsEscrow public immutable escrow;
    IZkLighter public immutable lighter;
    IERC20Min public immutable usdg;
    IWETH public immutable weth;
    IUniV3Pool public immutable pool;

    // ---------------------------------------------------------------- state
    struct Coin {
        address curve;
        address creator;
        uint16 market; // Lighter market id
        bool long;
        uint40 launchedAt;
        uint128 claimed; // ETH swept for this coin, all time
    }

    address public owner;
    address public pendingOwner;
    address public keeper;
    bool public launchesPaused;
    uint256 public launchCount;
    uint256 public totalClaimed; // ETH, all time
    uint256 public totalSwapped; // ETH swapped for USDG, all time
    uint256 public totalDeposited; // USDG deposited into Lighter, all time

    mapping(address token => Coin) public coins;
    address[] public allCoins;
    mapping(uint16 market => string) public marketSymbol; // empty = not listed

    // ---------------------------------------------------------------- events
    event Launched(
        address indexed token,
        address indexed curve,
        address indexed creator,
        uint16 market,
        bool long,
        string name,
        string symbol
    );
    event Claimed(address indexed token, uint256 amount);
    event ClaimSkipped(address indexed token);
    event Swapped(uint256 ethIn, uint256 usdgOut);
    event Deposited(uint16 indexed assetIndex, uint256 amount);
    event KeeperSet(address indexed keeper);
    event ApiKeySet(uint48 accountIndex, uint8 apiKeyIndex, bytes pubKey);
    event MarketListed(uint16 indexed market, string symbol);
    event MarketUnlisted(uint16 indexed market);
    event LaunchesPaused(bool paused);
    event OwnershipOffered(address indexed to);
    event OwnershipTransferred(address indexed from, address indexed to);

    error NotOwner();
    error Paused();
    error MarketNotListed();
    error WrongFee(uint256 expected);
    error BadInput();
    error NothingToDeposit();
    error UnknownCoin();
    error Reentrant();
    error NotKeeper();
    error Slippage(uint256 got, uint256 min);

    uint256 private _lock = 1;

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner();
        _;
    }

    modifier onlyKeeper() {
        if (msg.sender != keeper && msg.sender != owner) revert NotKeeper();
        _;
    }

    modifier nonReentrant() {
        if (_lock != 1) revert Reentrant();
        _lock = 2;
        _;
        _lock = 1;
    }

    constructor(address pons_, address escrow_, address lighter_, address pool_, address owner_) {
        if (pons_ == address(0) || escrow_ == address(0) || lighter_ == address(0) || pool_ == address(0) || owner_ == address(0)) {
            revert BadInput();
        }
        pons = IPonsFactory(pons_);
        escrow = IPonsEscrow(escrow_);
        lighter = IZkLighter(lighter_);
        pool = IUniV3Pool(pool_);
        weth = IWETH(IUniV3Pool(pool_).token0());
        usdg = IERC20Min(IUniV3Pool(pool_).token1());
        owner = owner_;
        keeper = owner_;
        emit OwnershipTransferred(address(0), owner_);
        emit KeeperSet(owner_);
    }

    receive() external payable {}

    // ---------------------------------------------------------------- launch

    struct LaunchArgs {
        string name;
        string symbol;
        string logo;
        string description;
        string x; // x.com handle or url, optional
        string telegram; // optional
        string website; // optional
    }

    /// @notice Launch a coin on Pons whose fees feed a 3x perp on `market`, long or short. Send exactly the Pons fee.
    function launch(LaunchArgs calldata a, uint16 market, bool long)
        external
        payable
        nonReentrant
        returns (address token, address curve)
    {
        if (launchesPaused) revert Paused();
        string memory sym = marketSymbol[market];
        if (bytes(sym).length == 0) revert MarketNotListed();
        uint256 fee = pons.launchFee();
        if (msg.value != fee) revert WrongFee(fee);
        uint256 nl = bytes(a.name).length;
        uint256 sl = bytes(a.symbol).length;
        if (nl == 0 || nl > 40 || sl == 0 || sl > 12 || bytes(a.logo).length > 300) revert BadInput();
        if (bytes(a.description).length > MAX_DESCRIPTION) revert BadInput();
        if (bytes(a.x).length > 120 || bytes(a.telegram).length > 120 || bytes(a.website).length > 160) revert BadInput();

        IPonsFactory.LaunchParams memory p;
        p.name = a.name;
        p.symbol = a.symbol;
        p.logo = a.logo;
        p.description = string.concat("[orbius:", long ? "long" : "short", ":", sym, ":3x] ", a.description);
        p.socials = IPonsFactory.Socials({
            telegram: a.telegram,
            twitter: a.x,
            discord: "",
            website: bytes(a.website).length == 0 ? "https://orbius.pw" : a.website,
            extra: ""
        });
        p.creatorFeeRecipient = address(this);
        p.creatorTaxBps = CREATOR_TAX_BPS;
        p.buybackEnabled = false;
        p.salt = keccak256(abi.encode(address(this), msg.sender, launchCount));

        (token, curve) = pons.launchToken{value: fee}(p, 0, address(0));
        if (coins[token].curve != address(0) || curve == address(0)) revert BadInput();
        coins[token] = Coin({
            curve: curve,
            creator: msg.sender,
            market: market,
            long: long,
            launchedAt: uint40(block.timestamp),
            claimed: 0
        });
        allCoins.push(token);
        unchecked {
            ++launchCount;
        }
        emit Launched(token, curve, msg.sender, market, long, a.name, a.symbol);
    }

    // ---------------------------------------------------------------- fees -> Lighter

    /// @notice Sweep each coin's fees into the Pons escrow, then take the ETH out. Anyone may call.
    /// @dev    A sweep that reverts (a graduated or empty curve) is skipped, never blocking the rest.
    function claim(address[] calldata tokens) external nonReentrant returns (uint256 total) {
        uint256 before = escrow.balanceOf(address(this));
        for (uint256 i = 0; i < tokens.length; ++i) {
            Coin storage c = coins[tokens[i]];
            if (c.curve == address(0)) revert UnknownCoin();
            try IPonsCurve(c.curve).sweepFees(0) {
                uint256 nowBal = escrow.balanceOf(address(this));
                uint256 got = nowBal - before;
                before = nowBal;
                if (got > 0) {
                    c.claimed += uint128(got);
                    total += got;
                    emit Claimed(tokens[i], got);
                }
            } catch {
                emit ClaimSkipped(tokens[i]);
            }
        }
        if (escrow.balanceOf(address(this)) > 0) escrow.claim();
        totalClaimed += total;
    }

    /// @notice Swap `ethIn` of this contract's ETH for USDG in the Uniswap v3 WETH/USDG pool, then deposit all of this
    ///         contract's USDG into its own Lighter account. The USDG comes back to this contract; nothing else can
    ///         receive it. Keeper or owner only, because `minUsdgOut` is the price protection.
    function swapAndDeposit(uint256 ethIn, uint256 minUsdgOut) external onlyKeeper nonReentrant returns (uint256 usdgOut, uint256 deposited) {
        if (ethIn == 0 || ethIn > address(this).balance || minUsdgOut == 0) revert BadInput();
        uint256 before = usdg.balanceOf(address(this));
        weth.deposit{value: ethIn}();
        pool.swap(address(this), true, int256(ethIn), MIN_SQRT_RATIO_PLUS_ONE, "");
        usdgOut = usdg.balanceOf(address(this)) - before;
        if (usdgOut < minUsdgOut) revert Slippage(usdgOut, minUsdgOut);
        totalSwapped += ethIn;
        emit Swapped(ethIn, usdgOut);
        deposited = _depositUsdg();
    }

    /// @notice Deposit any USDG this contract holds (for example a Lighter withdrawal that came back) into its own
    ///         Lighter account, perp side. Anyone may call.
    function depositUsdg() external nonReentrant returns (uint256 amount) {
        amount = _depositUsdg();
        if (amount == 0) revert NothingToDeposit();
    }

    /// @dev Uniswap v3 pays out USDG first, then asks for the WETH here. Only the pool may call, only during a swap.
    function uniswapV3SwapCallback(int256 amount0Delta, int256, bytes calldata) external {
        if (msg.sender != address(pool) || _lock != 2) revert BadInput();
        if (amount0Delta > 0) weth.transfer(address(pool), uint256(amount0Delta));
    }

    function _depositUsdg() internal returns (uint256 amount) {
        amount = usdg.balanceOf(address(this));
        if (amount < MIN_USDG_DEPOSIT) return 0;
        usdg.approve(address(lighter), amount);
        lighter.deposit(address(this), USDG_ASSET, ROUTE_PERP, amount);
        totalDeposited += amount;
        emit Deposited(USDG_ASSET, amount);
    }

    // ---------------------------------------------------------------- owner

    /// @notice Register the Lighter API key that trades this contract's account (or one of its sub-accounts).
    ///         Works once a first deposit has created the account. The key can trade; it can never withdraw elsewhere.
    function setApiKey(uint48 accountIndex, uint8 apiKeyIndex, bytes calldata pubKey) external onlyOwner {
        lighter.changePubKey(accountIndex, apiKeyIndex, pubKey);
        emit ApiKeySet(accountIndex, apiKeyIndex, pubKey);
    }

    /// @notice The hot wallet that runs swapAndDeposit. It can only swap this contract's ETH into USDG for this contract.
    function setKeeper(address k) external onlyOwner {
        keeper = k;
        emit KeeperSet(k);
    }

    function listMarket(uint16 market, string calldata symbol) external onlyOwner {
        uint256 l = bytes(symbol).length;
        if (l == 0 || l > 10) revert BadInput();
        marketSymbol[market] = symbol;
        emit MarketListed(market, symbol);
    }

    function listMarkets(uint16[] calldata markets, string[] calldata symbols) external onlyOwner {
        if (markets.length != symbols.length) revert BadInput();
        for (uint256 i = 0; i < markets.length; ++i) {
            uint256 l = bytes(symbols[i]).length;
            if (l == 0 || l > 10) revert BadInput();
            marketSymbol[markets[i]] = symbols[i];
            emit MarketListed(markets[i], symbols[i]);
        }
    }

    /// @notice Stops new launches on a market. Coins already launched on it keep their perp.
    function unlistMarket(uint16 market) external onlyOwner {
        delete marketSymbol[market];
        emit MarketUnlisted(market);
    }

    function setLaunchesPaused(bool paused) external onlyOwner {
        launchesPaused = paused;
        emit LaunchesPaused(paused);
    }

    function offerOwnership(address to) external onlyOwner {
        pendingOwner = to;
        emit OwnershipOffered(to);
    }

    function acceptOwnership() external {
        if (msg.sender != pendingOwner) revert NotOwner();
        emit OwnershipTransferred(owner, msg.sender);
        owner = msg.sender;
        pendingOwner = address(0);
    }

    // ---------------------------------------------------------------- views

    function coinCount() external view returns (uint256) {
        return allCoins.length;
    }

    /// @notice A page of launched coins, oldest first.
    function coinsPage(uint256 start, uint256 count) external view returns (address[] memory tokens, Coin[] memory info) {
        uint256 n = allCoins.length;
        if (start > n) start = n;
        uint256 end = start + count > n ? n : start + count;
        tokens = new address[](end - start);
        info = new Coin[](end - start);
        for (uint256 i = start; i < end; ++i) {
            tokens[i - start] = allCoins[i];
            info[i - start] = coins[allCoins[i]];
        }
    }
}
