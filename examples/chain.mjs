// Robinhood Chain (chain id 4663) and the Orbius contract, for the examples in this folder.
import { createPublicClient, defineChain, http } from 'viem';
import orbiusAbi from '../abi/Orbius.json' with { type: 'json' };

export const robinhood = defineChain({
  id: 4663,
  name: 'Robinhood Chain',
  nativeCurrency: { name: 'Ether', symbol: 'ETH', decimals: 18 },
  rpcUrls: { default: { http: ['https://rpc.mainnet.chain.robinhood.com'] } },
  blockExplorers: { default: { name: 'Blockscout', url: 'https://robinhoodchain.blockscout.com' } },
});

export const ORBIUS = '0x7242Ba4fECf99a168b17e2033cdE1378E8932E8D';
export const PONS = '0x7eD598BcEf8bd9Edd8C97A195C6d13f40801EC7e';
export { orbiusAbi };

// RPC_URL overrides the public endpoint, for example with your own node.
export const client = createPublicClient({ chain: robinhood, transport: http(process.env.RPC_URL) });
