import 'dart:io';
import 'dart:typed_data';

/// The IPv4 networks nobody on the internet is reached in, each with the
/// length of its prefix (IANA's special-purpose registry, and multicast).
const _specialV4 = [
  (0x00000000, 8), // 0.0.0.0/8, this network
  (0x0a000000, 8), // 10.0.0.0/8, private
  (0x64400000, 10), // 100.64.0.0/10, shared by carriers
  (0x7f000000, 8), // 127.0.0.0/8, loopback
  (0xa9fe0000, 16), // 169.254.0.0/16, link-local, clouds' metadata
  (0xac100000, 12), // 172.16.0.0/12, private
  (0xc0000000, 24), // 192.0.0.0/24, protocols
  (0xc0000200, 24), // 192.0.2.0/24, documentation
  (0xc0586300, 24), // 192.88.99.0/24, 6to4 relays
  (0xc0a80000, 16), // 192.168.0.0/16, private
  (0xc6120000, 15), // 198.18.0.0/15, benchmarks
  (0xc6336400, 24), // 198.51.100.0/24, documentation
  (0xcb007100, 24), // 203.0.113.0/24, documentation
  (0xe0000000, 3), // 224.0.0.0/3, multicast, reserved, broadcast
];

/// Whether [address] is one anybody on the internet reaches: never this
/// machine, a network it is on, nor an address kept for special uses, also
/// where an IPv6 address only carries such an IPv4 one. Other servers name
/// the addresses a federating server connects to, so it connects to no
/// other.
bool isPublicAddress(InternetAddress address) {
  final data = ByteData.sublistView(address.rawAddress);
  if (address.type == InternetAddressType.IPv4) {
    return _isPublicV4(data.getUint32(0));
  }
  if (address.type != InternetAddressType.IPv6) {
    return false;
  }
  final high = data.getUint32(0);
  final middle = (data.getUint32(4), data.getUint32(8));
  final isMapped = high == 0 && middle == (0, 0x0000ffff);
  final isTranslated = high == 0x0064ff9b && middle == (0, 0);
  if (isMapped || isTranslated) {
    return _isPublicV4(data.getUint32(12));
  }
  if (high >>> 16 == 0x2002) {
    // 6to4, which carries its IPv4 address after the prefix.
    return _isPublicV4(data.getUint32(2));
  }
  final isGlobal = high >>> 29 == 1; // 2000::/3
  final isProtocols = high >>> 9 == 0x20010000 >>> 9; // 2001::/23
  final isDocumentation =
      high == 0x20010db8 || high >>> 12 == 0x3fff0000 >>> 12; // 3fff::/20
  return isGlobal && !isProtocols && !isDocumentation;
}

bool _isPublicV4(int address) => !_specialV4.any(
  (network) =>
      address >>> (32 - network.$2) == network.$1 >>> (32 - network.$2),
);
