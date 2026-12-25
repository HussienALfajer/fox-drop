import { isIPv4 } from 'node:net';
import type { NetworkInterfaceInfo } from 'node:os';

// The addresses whose X-Forwarded-* headers the API believes (architecture
// §15.5). nginx runs on the host and reaches the container through a port
// published on 127.0.0.1, so its requests arrive from the gateway of one of
// the container's Docker networks. Docker picks which one and numbers the
// networks itself, so the gateways are read from the container's own
// interfaces: a network's gateway is its first address. That address stands
// for the whole host, so any process there that reaches the published port is
// believed too; the other containers on those networks are not. Loopback is
// the container itself, and the tests.
export function trustedProxies(interfaces: NodeJS.Dict<NetworkInterfaceInfo[]>): string[] {
  const gateways = Object.values(interfaces)
    .flatMap((addresses) => addresses ?? [])
    // A /32, as a VPN adapter on a development machine has, has no gateway.
    .filter(
      ({ address, netmask, internal }) =>
        !internal && isIPv4(address) && netmask !== '255.255.255.255',
    )
    .map(({ address, netmask }) => firstAddress(address, netmask));
  return ['loopback', ...gateways];
}

function firstAddress(address: string, netmask: string): string {
  const mask = netmask.split('.').map(Number);
  const network = address.split('.').map((octet, index) => Number(octet) & (mask[index] ?? 0));
  return [...network.slice(0, 3), (network[3] ?? 0) + 1].join('.');
}
