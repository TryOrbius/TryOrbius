// Perp markets a coin can pick at launch: Robinhood Lighter perps (api.rh.lighter.xyz), all traded at a fixed 3x.
// id = Lighter market_id. logo: a round tile at orbius.pw/img/logos (64px, or 128px for the ones taken from Robinhood Lighter's
// own market icons at assets.lighter.xyz/fe/token), or a one-colour mark at orbius.pw/img/marks drawn with a CSS mask.
export const LEVERAGE = 3;

export const MARKETS = [
  { id: 16, sym: 'TSLA', name: 'Tesla', kind: 'Stock', logo: 'https://orbius.pw/img/logos/TSLA.webp' },
  { id: 15, sym: 'NVDA', name: 'Nvidia', kind: 'Stock', logo: 'https://orbius.pw/img/logos/NVDA.webp' },
  { id: 1, sym: 'BTC', name: 'Bitcoin', kind: 'Crypto', mark: 'https://orbius.pw/img/marks/bitcoin.svg', tint: '#f7931a' },
  { id: 0, sym: 'ETH', name: 'Ether', kind: 'Crypto', mark: 'https://orbius.pw/img/marks/ethereum.svg', tint: '#8c8cff' },
  { id: 26, sym: 'SPY', name: 'S&P 500 ETF', kind: 'Index', logo: 'https://orbius.pw/img/logos/SPY.webp' },
  { id: 25, sym: 'QQQ', name: 'Nasdaq 100 ETF', kind: 'Index', logo: 'https://orbius.pw/img/logos/QQQ.webp' },
  { id: 10, sym: 'AAPL', name: 'Apple', kind: 'Stock', logo: 'https://orbius.pw/img/logos/AAPL.webp' },
  { id: 12, sym: 'GOOGL', name: 'Alphabet', kind: 'Stock', logo: 'https://orbius.pw/img/logos/GOOGL.webp' },
  { id: 14, sym: 'MSFT', name: 'Microsoft', kind: 'Stock', logo: 'https://orbius.pw/img/logos/MSFT.webp', tint: '#00a4ef' },
  { id: 11, sym: 'AMZN', name: 'Amazon', kind: 'Stock', mark: 'https://orbius.pw/img/marks/amazon.svg', tint: '#ff9900' },
  { id: 13, sym: 'META', name: 'Meta', kind: 'Stock', logo: 'https://orbius.pw/img/logos/META.webp' },
  { id: 18, sym: 'SPCX', name: 'SpaceX', kind: 'Pre-IPO', mark: 'https://orbius.pw/img/marks/spacex.svg', tint: '#e8e8f0' },
  { id: 42, sym: 'OPENAI', name: 'OpenAI', kind: 'Pre-IPO', mark: 'https://orbius.pw/img/marks/openai.svg', tint: '#e8e8f0' },
  { id: 4108, sym: 'ANT', name: 'Anthropic', kind: 'Pre-IPO', logo: 'https://orbius.pw/img/logos/ANT.webp' },
  { id: 3, sym: 'SOL', name: 'Solana', kind: 'Crypto', mark: 'https://orbius.pw/img/marks/solana.svg', tint: '#9e7bff' },
  { id: 2, sym: 'HYPE', name: 'Hyperliquid', kind: 'Crypto', logo: 'https://orbius.pw/img/logos/HYPE.webp', tint: '#97fce4' },
  { id: 40, sym: 'XAU', name: 'Gold', kind: 'Commodity', logo: 'https://orbius.pw/img/logos/XAU.webp', tint: '#e8c35a' },
  { id: 41, sym: 'XAG', name: 'Silver', kind: 'Commodity', logo: 'https://orbius.pw/img/logos/XAG.webp', tint: '#c9ced8' },
  { id: 4114, sym: 'WTI', name: 'Crude oil', kind: 'Commodity', logo: 'https://orbius.pw/img/logos/WTI.webp', tint: '#aeb4bb' },
  { id: 31, sym: 'MU', name: 'Micron', kind: 'Stock', logo: 'https://orbius.pw/img/logos/MU.webp' },
  { id: 29, sym: 'AMD', name: 'AMD', kind: 'Stock', logo: 'https://orbius.pw/img/logos/AMD.webp' },
  { id: 24, sym: 'CRCL', name: 'Circle', kind: 'Stock', logo: 'https://orbius.pw/img/logos/CRCL.webp' },
  { id: 4110, sym: 'SNDK', name: 'Sandisk', kind: 'Stock', logo: 'https://orbius.pw/img/logos/SNDK.webp' },
  { id: 23, sym: 'COIN', name: 'Coinbase', kind: 'Stock', mark: 'https://orbius.pw/img/marks/coinbase.svg', tint: '#3d7bff' },
  { id: 34, sym: 'PLTR', name: 'Palantir', kind: 'Stock', logo: 'https://orbius.pw/img/logos/PLTR.webp' },
  { id: 30, sym: 'INTC', name: 'Intel', kind: 'Stock', logo: 'https://orbius.pw/img/logos/INTC.webp' },
  { id: 46, sym: 'TSM', name: 'TSMC', kind: 'Stock', logo: 'https://orbius.pw/img/logos/TSM.webp' },
  { id: 17, sym: 'ORCL', name: 'Oracle', kind: 'Stock', mark: 'https://orbius.pw/img/marks/oracle.svg', tint: '#f80000' },
  { id: 4118, sym: 'MSTR', name: 'Strategy', kind: 'Stock', logo: 'https://orbius.pw/img/logos/MSTR.webp' },
  { id: 19, sym: 'BABA', name: 'Alibaba', kind: 'Stock', logo: 'https://orbius.pw/img/logos/BABA.webp' },
  { id: 6, sym: 'XRP', name: 'XRP', kind: 'Crypto', mark: 'https://orbius.pw/img/marks/xrp.svg', tint: '#d8dbe6' },
  { id: 4, sym: 'ZEC', name: 'Zcash', kind: 'Crypto', mark: 'https://orbius.pw/img/marks/zcash.svg', tint: '#f4b728' },
  { id: 44, sym: 'PONS', name: 'Pons', kind: 'Crypto', logo: 'https://orbius.pw/img/logos/PONS.webp', tint: '#ffb35c' },
];

export const BY_ID = new Map(MARKETS.map((m) => [m.id, m]));
export const BY_SYM = new Map(MARKETS.map((m) => [m.sym, m]));

// The mode tag every Orbius coin carries in its Pons description, so anyone can read its perp from the launch calldata.
//   "[orbius:short:TSLA:3x] ..."   side = long | short
export const MODE_RE = /^\[orbius:(long|short):([A-Z0-9]{1,10}):3x\]/;
export const modeTag = (side, sym) => `[orbius:${side}:${sym}:3x]`;
export function parseMode(description) {
  const m = MODE_RE.exec(String(description || ''));
  if (!m || !BY_SYM.has(m[2])) return null;
  return { side: m[1], sym: m[2], market: BY_SYM.get(m[2]).id, leverage: LEVERAGE };
}
export const modeKey = (side, sym) => `${side}:${sym}`;
export const modeLabel = (side, sym) => `${side === 'long' ? 'Long' : 'Short'} ${sym} ${LEVERAGE}x`;
