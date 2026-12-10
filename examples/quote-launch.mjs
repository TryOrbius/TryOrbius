// Prepares a launch without sending it: checks the market, reads the live Pons fee and builds the calldata
// your wallet would send to Orbius.
// node quote-launch.mjs "Moon Cat" MCAT TSLA long
import { encodeFunctionData, formatEther } from 'viem';
import { client, ORBIUS, PONS, orbiusAbi } from './chain.mjs';
import { MARKETS } from '../markets/markets.js';

const [name = 'Moon Cat', symbol = 'MCAT', perp = 'TSLA', side = 'long'] = process.argv.slice(2);
const market = MARKETS.find((m) => m.sym === perp.toUpperCase());
if (!market) throw new Error(`${perp} is not on the menu. Markets: ${MARKETS.map((m) => m.sym).join(', ')}`);

const listed = await client.readContract({ address: ORBIUS, abi: orbiusAbi, functionName: 'marketSymbol', args: [market.id] });
if (!listed) throw new Error(`${market.sym} is not listed on the contract right now`);

const fee = await client.readContract({
  address: PONS,
  abi: [{ type: 'function', name: 'launchFee', stateMutability: 'view', inputs: [], outputs: [{ type: 'uint256' }] }],
  functionName: 'launchFee',
});

const args = { name, symbol, logo: '', description: '', x: '', telegram: '', website: '' };
const long = side.toLowerCase() !== 'short';
const data = encodeFunctionData({ abi: orbiusAbi, functionName: 'launch', args: [args, market.id, long] });

console.log(`Launch ${name} ($${symbol}) feeding ${long ? 'Long' : 'Short'} ${market.sym} 3x`);
console.log(`to:    ${ORBIUS}`);
console.log(`value: ${formatEther(fee)} ETH (the Pons launch fee; Orbius adds nothing)`);
console.log(`data:  ${data.slice(0, 74)}... (${(data.length - 2) / 2} bytes)`);
console.log('\nSend it from your own wallet, or launch on https://orbius.pw/launch');
