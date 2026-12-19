import dns from 'node:dns/promises';
import net from 'node:net';

export class InvalidTargetUrlError extends Error {
  constructor(message: string) {
    super(message);
    this.name = 'InvalidTargetUrlError';
  }
}

const BLOCKED_HOST_SUFFIXES = ['.localhost', '.local', '.internal', '.localdomain'];

function isBlockedIpv4Octets(a: number, b: number, c: number, _d: number): boolean {
  if (a === 0) return true; // 0.0.0.0/8
  if (a === 10) return true; // 10.0.0.0/8
  if (a === 100 && b >= 64 && b <= 127) return true; // 100.64.0.0/10 (CGNAT)
  if (a === 127) return true; // 127.0.0.0/8 (loopback)
  if (a === 169 && b === 254) return true; // 169.254.0.0/16 (link-local & cloud metadata)
  if (a === 172 && b >= 16 && b <= 31) return true; // 172.16.0.0/12
  if (a === 192 && b === 0 && c === 0) return true; // 192.0.0.0/24
  if (a === 192 && b === 0 && c === 2) return true; // 192.0.2.0/24 (TEST-NET-1)
  if (a === 192 && b === 88 && c === 99) return true; // 192.88.99.0/24 (6to4 relay)
  if (a === 192 && b === 168) return true; // 192.168.0.0/16
  if (a === 198 && (b === 18 || b === 19)) return true; // 198.18.0.0/15 (benchmarking)
  if (a === 198 && b === 51 && c === 100) return true; // 198.51.100.0/24 (TEST-NET-2)
  if (a === 203 && b === 0 && c === 113) return true; // 203.0.113.0/24 (TEST-NET-3)
  if (a >= 224) return true; // 224.0.0.0/4 multicast + 240.0.0.0/4 reserved
  return false;
}

function parseIpv4Octets(ip: string): [number, number, number, number] | null {
  const parts = ip.split('.');
  if (parts.length !== 4) return null;
  const nums = parts.map((p) => (/^\d{1,3}$/.test(p) ? Number(p) : -1));
  if (nums.some((n) => n < 0 || n > 255)) return null;
  return [nums[0], nums[1], nums[2], nums[3]];
}

function parseIpv6Groups(ip: string): number[] | null {
  const clean = ip.split('%')[0].toLowerCase();
  if (!clean.includes(':')) return null;

  const [leftRaw, rightRaw, ...extra] = clean.split('::');
  if (extra.length > 0) return null;

  const expandSide = (side: string): number[] | null => {
    if (!side) return [];
    const tokens = side.split(':');
    const out: number[] = [];
    for (let i = 0; i < tokens.length; i++) {
      const tok = tokens[i];
      if (tok.includes('.')) {
        if (i !== tokens.length - 1) return null;
        const octets = parseIpv4Octets(tok);
        if (!octets) return null;
        out.push((octets[0] << 8) | octets[1], (octets[2] << 8) | octets[3]);
      } else if (/^[0-9a-f]{1,4}$/.test(tok)) {
        out.push(parseInt(tok, 16));
      } else {
        return null;
      }
    }
    return out;
  };

  const left = expandSide(leftRaw);
  const right = rightRaw !== undefined ? expandSide(rightRaw) : [];
  if (!left || !right) return null;

  if (rightRaw !== undefined) {
    const missing = 8 - (left.length + right.length);
    if (missing < 1) return null;
    return [...left, ...new Array(missing).fill(0), ...right];
  }
  return left.length === 8 ? left : null;
}

/**
 * Returns true if the given IPv4 or IPv6 address belongs to a private,
 * loopback, link-local, metadata, multicast, or otherwise non-public range.
 */
export function isBlockedIp(ip: string): boolean {
  const clean = ip.split('%')[0].trim().replace(/^\[|\]$/g, '');
  const version = net.isIP(clean);
  if (version === 0) return true;

  if (version === 4) {
    const octets = parseIpv4Octets(clean);
    return !octets || isBlockedIpv4Octets(...octets);
  }

  const g = parseIpv6Groups(clean);
  if (!g) return true;

  // ::/128 (unspecified) and ::1/128 (loopback)
  if (g.slice(0, 7).every((x) => x === 0) && (g[7] === 0 || g[7] === 1)) {
    return true;
  }
  // IPv4-mapped ::ffff:0:0/96 or IPv4-translated ::ffff:0:0:0/96
  if (
    (g.slice(0, 5).every((x) => x === 0) && g[5] === 0xffff) ||
    (g.slice(0, 4).every((x) => x === 0) && g[4] === 0xffff && g[5] === 0)
  ) {
    return isBlockedIpv4Octets(g[6] >> 8, g[6] & 0xff, g[7] >> 8, g[7] & 0xff);
  }
  // NAT64 64:ff9b::/96
  if (g[0] === 0x0064 && g[1] === 0xff9b && g.slice(2, 6).every((x) => x === 0)) {
    return isBlockedIpv4Octets(g[6] >> 8, g[6] & 0xff, g[7] >> 8, g[7] & 0xff);
  }
  // 6to4 2002::/16 carrying embedded IPv4
  if (g[0] === 0x2002) {
    return isBlockedIpv4Octets(g[1] >> 8, g[1] & 0xff, g[2] >> 8, g[2] & 0xff);
  }
  if ((g[0] & 0xfe00) === 0xfc00) return true; // fc00::/7 ULA
  if ((g[0] & 0xffc0) === 0xfe80) return true; // fe80::/10 link-local
  if ((g[0] & 0xffc0) === 0xfec0) return true; // fec0::/10 deprecated site-local
  if ((g[0] & 0xff00) === 0xff00) return true; // ff00::/8 multicast
  if (g[0] === 0x2001 && g[1] === 0x0db8) return true; // 2001:db8::/32 docs

  return false;
}

/**
 * Strictly validates that a target URL uses public HTTP/HTTPS, standard ports,
 * and resolves exclusively to public IP addresses.
 */
export async function assertSafePublicUrl(rawUrl: string): Promise<URL> {
  let parsed: URL;
  try {
    parsed = new URL(rawUrl);
  } catch {
    throw new InvalidTargetUrlError('Please enter a valid website URL.');
  }

  if (parsed.protocol !== 'http:' && parsed.protocol !== 'https:') {
    throw new InvalidTargetUrlError('Only public HTTP and HTTPS URLs are supported.');
  }

  if (parsed.username || parsed.password) {
    throw new InvalidTargetUrlError('URLs with embedded credentials are not allowed.');
  }

  if (
    parsed.port !== '' &&
    !(parsed.protocol === 'http:' && parsed.port === '80') &&
    !(parsed.protocol === 'https:' && parsed.port === '443')
  ) {
    throw new InvalidTargetUrlError('Non-standard network ports are not permitted.');
  }

  const host = parsed.hostname.replace(/^\[|\]$/g, '').toLowerCase();
  if (!host) {
    throw new InvalidTargetUrlError('Target URL must include a valid hostname.');
  }

  if (host === 'localhost' || BLOCKED_HOST_SUFFIXES.some((suffix) => host.endsWith(suffix))) {
    throw new InvalidTargetUrlError('Local and internal hostnames cannot be audited.');
  }

  if (net.isIP(host)) {
    if (isBlockedIp(host)) {
      throw new InvalidTargetUrlError('Private, loopback, and metadata IP addresses are blocked.');
    }
    return parsed;
  }

  if (!host.includes('.')) {
    throw new InvalidTargetUrlError('Please provide a public domain name (e.g. example.com).');
  }

  let resolved: { address: string }[];
  try {
    resolved = await Promise.race([
      dns.lookup(host, { all: true, verbatim: true }),
      new Promise<never>((_, reject) =>
        setTimeout(() => reject(new Error('DNS_TIMEOUT')), 5000)
      ),
    ]);
  } catch {
    throw new InvalidTargetUrlError(`Could not resolve public DNS for "${host}".`);
  }

  if (!resolved || resolved.length === 0) {
    throw new InvalidTargetUrlError(`No public DNS records found for "${host}".`);
  }

  for (const record of resolved) {
    if (isBlockedIp(record.address)) {
      throw new InvalidTargetUrlError('Target domain resolves to a restricted or internal network address.');
    }
  }

  return parsed;
}

async function readResponseTextCapped(response: Response, maxBytes: number): Promise<string> {
  if (!response.body) {
    const txt = await response.text();
    return txt.length > maxBytes ? txt.slice(0, maxBytes) : txt;
  }

  const reader = response.body.getReader();
  const chunks: Uint8Array[] = [];
  let total = 0;

  while (true) {
    const { done, value } = await reader.read();
    if (done || !value) break;
    if (total + value.byteLength > maxBytes) {
      chunks.push(value.subarray(0, maxBytes - total));
      await reader.cancel().catch(() => {});
      break;
    }
    chunks.push(value);
    total += value.byteLength;
  }

  const merged = new Uint8Array(total);
  let offset = 0;
  for (const chunk of chunks) {
    merged.set(chunk, offset);
    offset += chunk.byteLength;
  }
  return new TextDecoder('utf-8', { fatal: false }).decode(merged);
}

/**
 * Performs an SSRF-safe fetch with manual redirect hopping and DNS IP validation on each hop.
 */
export async function fetchPublicUrlSafely(
  initialUrl: string,
  options: {
    headers?: Record<string, string>;
    timeoutMs?: number;
    maxRedirects?: number;
    maxBytes?: number;
  } = {}
): Promise<{ response: Response; finalUrl: string; html: string; ttfbMs: number }> {
  const maxRedirects = options.maxRedirects ?? 4;
  const timeoutMs = options.timeoutMs ?? 12000;
  const maxBytes = options.maxBytes ?? 2 * 1024 * 1024;

  let currentUrl = initialUrl;
  const overallStart = Date.now();

  for (let hop = 0; hop <= maxRedirects; hop++) {
    const safeUrl = await assertSafePublicUrl(currentUrl);
    const controller = new AbortController();
    const timeoutId = setTimeout(() => controller.abort(), timeoutMs);

    try {
      const response = await fetch(safeUrl.toString(), {
        redirect: 'manual',
        signal: controller.signal,
        headers: options.headers,
      });

      if ([301, 302, 303, 307, 308].includes(response.status)) {
        const location = response.headers.get('location');
        await response.body?.cancel().catch(() => {});
        if (!location) {
          throw new InvalidTargetUrlError('Redirect response missing destination location.');
        }
        if (hop === maxRedirects) {
          throw new InvalidTargetUrlError('Too many HTTP redirects while reaching target domain.');
        }
        currentUrl = new URL(location, safeUrl).toString();
        continue;
      }

      const ttfbMs = Date.now() - overallStart;
      const html = await readResponseTextCapped(response, maxBytes);
      return { response, finalUrl: safeUrl.toString(), html, ttfbMs };
    } finally {
      clearTimeout(timeoutId);
    }
  }

  throw new InvalidTargetUrlError('Too many HTTP redirects while reaching target domain.');
}
