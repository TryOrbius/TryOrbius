<p align="center">
  <img src="media/orbius-mark.png" width="84" alt="Orbius logo">
</p>

<h1 align="center">Orbius</h1>

<p align="center">
  <b>$ORBIUS CA:</b> <code>0x59d9e2fd659f9ec34abc12e703a936cc1f99dcd0</code> &nbsp;·&nbsp; <a href="https://ponsfamily.com/launchpad/0x59d9e2fd659f9ec34abc12e703a936cc1f99dcd0"><b>Buy on Pons</b></a>
</p>

<p align="center">
  <b>The perp launchpad for Robinhood Chain.</b><br>
  Launch a coin on Pons and pick a perp. Every fee it earns goes into a 3x position on Robinhood Lighter.
</p>

<p align="center">
  <a href="https://orbius.pw">Website</a> &nbsp;·&nbsp;
  <a href="https://orbius.pw/app">Launchpad</a> &nbsp;·&nbsp;
  <a href="https://orbius.pw/launch">Launch a coin</a> &nbsp;·&nbsp;
  <a href="https://orbius.pw/docs">Docs</a> &nbsp;·&nbsp;
  <a href="https://x.com/TryOrbius">X</a> &nbsp;·&nbsp;
  <a href="https://t.me/orbius_ai">Telegram bot</a> &nbsp;·&nbsp;
  <a href="https://ponsfamily.com/launchpad/0x59d9e2fd659f9ec34abc12e703a936cc1f99dcd0">Buy $ORBIUS</a>
</p>

<p align="center">
  <img src="media/orbius-hero.gif" width="640" alt="The Orbius hero on orbius.pw: the three-cube mark glides to the centre, turns solid, then breaks into particles as you scroll">
</p>

---

## What Orbius is

Orbius is a launchpad on Robinhood Chain where every coin comes with a perp. When you launch, you pick a market and a side: short Tesla, long Bitcoin, long gold. From then on, the coin's trading fees are claimed and posted as margin on that market and side, at 3x, on Robinhood Lighter.

- **Coins** launch on [Pons](https://ponsfamily.com), the bonding-curve launchpad on Robinhood Chain, and trade there from the first block.
- **Perps** trade on Robinhood Lighter, the perp exchange that settles on Robinhood Chain, with USDG as collateral.
- **Orbius** is the contract in between: it launches the coin, receives its creator fees, swaps them for USDG and deposits them into its own Lighter account.

## How it works

| Step | What happens |
|---|---|
| 1. Launch | Add an image, a name, a ticker and links, pick one of 33 markets and a side. One transaction to the Orbius contract launches the coin on Pons. |
| 2. Trade | The coin trades on its Pons curve like any Pons coin. |
| 3. Claim | Anyone can call `claim`. It sweeps each coin's fees on Pons and takes the ETH out of the Pons fee escrow. |
| 4. Swap and deposit | The keeper calls `swapAndDeposit`: ETH is swapped for USDG in the Uniswap v3 WETH/USDG pool and deposited into the contract's own Robinhood Lighter account. |
| 5. Post at 3x | The USDG goes to the account for the coin's market and side, and the position is topped up to about 3x. |

**Fees per trade on an Orbius coin**

| Part | Share of every trade |
|---|---|
| Creator fee | 1% |
| Creator share of the Pons trading fee | 0.7% (70% of the 1% fee) |
| **Into the perp** | **1.7%, all of it** |

| Launch terms | |
|---|---|
| Launch fee | 0.0005 ETH, paid to Pons. Orbius adds nothing on top. |
| Dev buy | None. You launch, then buy on Pons like everyone else. |
| Market and side | Fixed for the life of the coin, written into its Pons description as a tag such as `[orbius:short:TSLA:3x]`. |
| Leverage | 3x, for every coin. |

Coins that pick the same market and side share one position. A coin's slice is the margin it added divided by the margin all coins on that side added. Profit and loss stay in the position; the perp is the coin's running bet, out in the open.

**Who can move the money.** The contract has no withdraw function. Its ETH can only be swapped for USDG that comes back to the contract, and its USDG can only go into its own Lighter account. The operator can run the swap, set the Lighter API key that places trades, list markets and pause new launches. It cannot send funds anywhere else.

## Launch and trade from Telegram

<img src="media/telegram-bot.gif" width="300" align="right" alt="A real session with the Orbius Launcher bot in Telegram: the start menu, the coin list, a coin card and a six-step launch">

[Orbius Launcher](https://t.me/orbius_ai) is the Orbius bot on Telegram. Open it, tap Start, and you get:

- **Launch**: name, ticker, logo, description, perp and side, in six steps, or one line such as `Moon Cat, MCAT, TSLA long`.
- **Buy and Sell**: any Orbius coin, with a quote and a Confirm button before anything is spent.
- **Coins**: the newest launches, each with its perp, price, market cap and links.
- **Wallet**: a wallet the bot holds for you. You can export its key or withdraw any time, so keep in it only what you trade with.

Prelim: buys in the bot are capped at 0.5 ETH. Trading happens in private chats only.

<br clear="right">

## Contracts and accounts

Robinhood Chain mainnet, chain id `4663`.

| Contract | Address |
|---|---|
| **Orbius** | [`0x7242Ba4fECf99a168b17e2033cdE1378E8932E8D`](https://robinhoodchain.blockscout.com/address/0x7242Ba4fECf99a168b17e2033cdE1378E8932E8D) |
| Pons launch factory | [`0x7eD598BcEf8bd9Edd8C97A195C6d13f40801EC7e`](https://robinhoodchain.blockscout.com/address/0x7eD598BcEf8bd9Edd8C97A195C6d13f40801EC7e) |
| Pons fee escrow | [`0xd3AFEB2a57f70eF218Aa82451c51B2fb0416Ac9e`](https://robinhoodchain.blockscout.com/address/0xd3AFEB2a57f70eF218Aa82451c51B2fb0416Ac9e) |
| Robinhood Lighter (ZkLighter) | [`0x94bAB9693Ba2f6358507eFfcbd372b0660AFfF9d`](https://robinhoodchain.blockscout.com/address/0x94bAB9693Ba2f6358507eFfcbd372b0660AFfF9d) |
| USDG | [`0x5fc5360D0400a0Fd4f2af552ADD042D716F1d168`](https://robinhoodchain.blockscout.com/address/0x5fc5360D0400a0Fd4f2af552ADD042D716F1d168) |
| Uniswap v3 WETH/USDG 0.01% | [`0x52e65B17fB6E5BA00Ed806f37Afcd2DaA50271Ca`](https://robinhoodchain.blockscout.com/address/0x52e65B17fB6E5BA00Ed806f37Afcd2DaA50271Ca) |

Orbius was deployed on 2026-12-10 at 05:34 UTC in block 134478630. Its source is verified on [Sourcify](https://repo.sourcify.dev/4663/0x7242Ba4fECf99a168b17e2033cdE1378E8932E8D) with an exact match.

## $ORBIUS

$ORBIUS is the house coin, live on Pons. It launched directly on Pons, not through the Orbius contract, so its fees do not feed a perp.

| | |
|---|---|
| **$ORBIUS contract address** | [`0x59d9e2fd659f9ec34abc12e703a936cc1f99dcd0`](https://robinhoodchain.blockscout.com/address/0x59d9e2fd659f9ec34abc12e703a936cc1f99dcd0) |
| Buy on Pons | https://ponsfamily.com/launchpad/0x59d9e2fd659f9ec34abc12e703a936cc1f99dcd0 |

Trust only this address, the one on [orbius.pw](https://orbius.pw) and the one posted by [@TryOrbius](https://x.com/TryOrbius).

## What is in this repository

This repository holds the Orbius contract, its tests, the ABI, the market list and examples. The website, its APIs, the keeper and the Telegram bot run from a private repository and are not published here.

```
contracts/
  src/Orbius.sol            the launchpad contract
  test/Orbius.t.sol         unit tests (13)
  test/OrbiusFork.t.sol     fork test against Robinhood Chain
  script/Deploy.s.sol       deployment and market listing
  deployments.json          live addresses
abi/Orbius.json             contract ABI
markets/markets.js          the 33 perp markets a coin can pick, with Lighter market ids
examples/                   viem scripts: read launched coins, prepare a launch
docs/how-it-works.md        the long version of this page
media/                      logo and the GIFs on this page
```

## Run it

Contracts ([Foundry](https://github.com/foundry-rs/foundry)):

```bash
cd contracts
forge install foundry-rs/forge-std --no-git
forge test
FORK_RPC=https://rpc.mainnet.chain.robinhood.com forge test --match-contract OrbiusFork -vv
```

Examples ([viem](https://github.com/wevm/viem), Node 20 or later):

```bash
cd examples
npm install
node read-coins.mjs 10
node quote-launch.mjs "Moon Cat" MCAT TSLA long
```

`quote-launch.mjs` reads the live Pons fee and builds the transaction your wallet would send. It never sends anything.

## Markets

Every coin picks one of these, long or short, at 3x:

| Kind | Markets |
|---|---|
| Stocks | TSLA, NVDA, AAPL, GOOGL, MSFT, AMZN, META, MU, AMD, CRCL, SNDK, COIN, PLTR, INTC, TSM, ORCL, MSTR, BABA |
| Indexes | SPY, QQQ |
| Pre-IPO | SPCX (SpaceX), OPENAI, ANT (Anthropic) |
| Crypto | BTC, ETH, SOL, HYPE, XRP, ZEC, PONS |
| Commodities | XAU (gold), XAG (silver), WTI (crude oil) |

## Risks

- **Perps can lose.** A 3x position loses three times the market's move and can be liquidated.
- **Funding.** Perp positions pay or receive funding over time.
- **Operator.** Trades are placed by the operator's keeper. It can be late, go down, or trade badly. It cannot withdraw.
- **Contracts.** Orbius, Pons and Lighter are smart contracts and can have bugs.
- **Coins.** Coins launched here are memecoins. Their price has nothing to do with the perp, and they can go to zero.

Nothing here is investment advice.

## Official links

| | |
|---|---|
| Website | https://orbius.pw |
| Launchpad | https://orbius.pw/app |
| Launch a coin | https://orbius.pw/launch |
| Docs | https://orbius.pw/docs |
| X | https://x.com/TryOrbius |
| Telegram bot | https://t.me/orbius_ai |
| GitHub | https://github.com/TryOrbius |
| $ORBIUS contract address | 0x59d9e2fd659f9ec34abc12e703a936cc1f99dcd0 |
| Buy $ORBIUS | https://ponsfamily.com/launchpad/0x59d9e2fd659f9ec34abc12e703a936cc1f99dcd0 |
| Orbius contract | https://robinhoodchain.blockscout.com/address/0x7242Ba4fECf99a168b17e2033cdE1378E8932E8D |
| Pons | https://ponsfamily.com |
| Lighter | https://lighter.xyz |
| Robinhood Lighter API | https://api.rh.lighter.xyz |
| Robinhood Chain explorer | https://robinhoodchain.blockscout.com |

Orbius is an independent project, integrated with Pons and Robinhood Lighter. Robinhood, Pons and Lighter are the marks of their owners.

<p align="center"><sub>&copy; 2026 Orbius Finance Lab LLC &nbsp;·&nbsp; MIT License</sub></p>
