import type { NetworkInterfaceInfo } from 'node:os';
import { describe, expect, it } from 'vitest';
import { trustedProxies } from './trusted-proxies.js';

function ipv4(address: string, netmask: string, internal = false): NetworkInterfaceInfo {
  return { address, netmask, family: 'IPv4', mac: '02:42:ac:1e:00:02', internal, cidr: null };
}

describe('trustedProxies', () => {
  it("is loopback and the gateway of each of the container's networks", () => {
    const trusted = trustedProxies({
      lo: [ipv4('127.0.0.1', '255.0.0.0', true)],
      eth0: [ipv4('172.30.0.2', '255.255.0.0')],
      eth1: [ipv4('172.31.0.7', '255.255.0.0')],
    });

    expect(trusted).toEqual(['loopback', '172.30.0.1', '172.31.0.1']);
  });

  it('finds the gateway of a network that starts inside an octet', () => {
    // Docker's 192.168.0.0/16 pool is handed out as /20 networks.
    const trusted = trustedProxies({ eth0: [ipv4('192.168.55.200', '255.255.240.0')] });

    expect(trusted).toEqual(['loopback', '192.168.48.1']);
  });

  it('leaves out an address with no network around it, such as a VPN adapter', () => {
    const trusted = trustedProxies({ vpn: [ipv4('100.64.0.255', '255.255.255.255')] });

    expect(trusted).toEqual(['loopback']);
  });

  it('leaves IPv6 addresses out: Docker reaches the container over IPv4', () => {
    const trusted = trustedProxies({
      eth0: [
        {
          address: 'fd00::2',
          netmask: 'ffff:ffff:ffff:ffff::',
          family: 'IPv6',
          mac: '02:42:ac:1e:00:02',
          internal: false,
          cidr: null,
          scopeid: 0,
        },
      ],
    });

    expect(trusted).toEqual(['loopback']);
  });
});
