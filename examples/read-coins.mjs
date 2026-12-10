// Lists the coins launched through Orbius, newest first, with the perp each one feeds.
// node read-coins.mjs [count]
import { client, ORBIUS, orbiusAbi } from './chain.mjs';
import { MARKETS } from '../markets/markets.js';

const want = Number(process.argv[2] || 10);
const read = (functionName, args = []) => client.readContract({ address: ORBIUS, abi: orbiusAbi, functionName, args });

const total = Number(await read('coinCount'));
const start = Math.max(0, total - want);
const [tokens, info] = await read('coinsPage', [BigInt(start), BigInt(want)]);
const sym = (id) => MARKETS.find((m) => m.id === id)?.sym ?? `market ${id}`;

console.log(`${total} coins launched through Orbius\n`);
for (let i = tokens.length - 1; i >= 0; i--) {
  const c = info[i];
  const when = new Date(Number(c.launchedAt) * 1000).toISOString().replace('T', ' ').slice(0, 16);
  console.log(`${tokens[i]}  ${c.long ? 'Long ' : 'Short'} ${sym(c.market).padEnd(6)} 3x  launched ${when} UTC`);
}
