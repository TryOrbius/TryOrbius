# How Orbius works

Orbius is a launchpad on Robinhood Chain where every coin comes with a perp. When you launch, you pick a market and a side: short Tesla, long Bitcoin, long gold. From then on, the coin's trading fees are claimed and posted as margin on that market and side, at 3x, on Robinhood Lighter.

The live version of this page is at https://orbius.pw/docs.

## Overview

- Coins launch on Pons, the bonding-curve launchpad on Robinhood Chain, and trade there from the first block.
- Perps trade on Robinhood Lighter, the perp exchange that settles on Robinhood Chain, with USDG as collateral.
- Orbius is the contract in between: it launches the coin, receives its creator fees, swaps them for USDG and deposits them into its own Lighter account.

## Launching a coin

On the launch page (https://orbius.pw/launch) or in the Telegram bot (https://t.me/orbius_ai) you give an image, a name, a ticker, an optional description and links, then pick one of 33 markets and a side. One transaction to the Orbius contract calls `launch(args, market, long)`, which launches the coin on Pons.

| | |
|---|---|
| Launch fee | 0.0005 ETH, paid to Pons. Send exactly the fee; Orbius adds nothing on top. |
| Dev buy | None. You launch, then buy on Pons like everyone else. |
| Market and side | Fixed for the life of the coin, written into its Pons description as a tag such as `[orbius:short:TSLA:3x]`. |
| Leverage | 3x, for every coin. |
| Limits | Name up to 40 bytes, ticker up to 12, description up to 400. |

The contract sets itself as the coin's creator-fee recipient with a 1% creator tax. Each launch is recorded on chain (`coins(token)`, `coinsPage(start, count)`) with its curve, the wallet that launched it, its market, its side and the time.

## Where the fees go

Every trade on an Orbius coin pays the Pons fees. The creator part goes to the Orbius contract:

| Part | Share of every trade |
|---|---|
| Creator fee | 1% |
| Creator share of the Pons trading fee | 0.7% (70% of the 1% fee) |
| Into the perp | 1.7%, all of it |

Right after a launch, Pons charges early buyers a much higher fee for a short window to discourage sniping. The creator share of that fee is routed to the perp the same way.

About every 30 minutes a keeper runs these steps, all visible on chain or on Lighter:

1. **Claim.** Anyone can call `claim(tokens)`. It sweeps each coin's fees on Pons, records how much each coin earned, and takes the ETH out of the Pons fee escrow. A sweep that fails (an empty or graduated curve) is skipped and never blocks the rest.
2. **Swap and deposit.** The keeper calls `swapAndDeposit(ethIn, minUsdgOut)`. The contract swaps its ETH for USDG in the Uniswap v3 WETH/USDG pool on Robinhood Chain, with a minimum price set from the market, and deposits the USDG into its own Robinhood Lighter account.
3. **Post at 3x.** The USDG moves to the account for the coin's market and side, and the keeper adds to the position so it stays at about 3x the account's collateral.

Lighter has a 10 USDG minimum order, so small claims wait in the contract or the account until there is enough to trade.

## Shared positions

Every coin that picked the same market and side shares one position, for example Short TSLA 3x. A coin's slice is the margin it added divided by the margin all coins on that side added, so a coin that brings more fees owns more of the position. Each coin page on orbius.pw shows its slice, the whole position and the account number, which anyone can check on the Lighter API.

Profit and loss stay in the position. They are not paid out to holders: the perp is the coin's running bet, out in the open.

## Who can move the money

The Orbius contract has no withdraw function. Its ETH can only be swapped for USDG that comes back to the contract, and its USDG can only go into its own Lighter account. Lighter sends any withdrawal back to the account's owner on Robinhood Chain, which is the contract itself, and moving funds to another Lighter account needs a wallet signature that a contract cannot make.

What the operator can do: run the swap (choosing its minimum price), set the Lighter API key that places the trades, list markets for new launches, and pause new launches. The API key can trade inside the Orbius accounts. It cannot send funds anywhere else. Every trade is visible on Lighter.

## Risks

- **Perps can lose.** A 3x position loses three times the market's move. If the market moves far enough against it, the position can be liquidated and its margin lost.
- **Funding.** Perp positions pay or receive funding over time, which adds to or takes from the position.
- **Operator.** Trades are placed by the operator's keeper. It can be late, go down, or trade badly. It cannot withdraw.
- **Contracts.** Orbius, Pons and Lighter are smart contracts and can have bugs.
- **Coins.** Coins launched here are memecoins. Their price has nothing to do with the perp, and they can go to zero.

Nothing on Orbius is investment advice.
