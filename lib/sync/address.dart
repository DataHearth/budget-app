import 'dart:io';

/// Where a device listens, written `host:port`, or `[host]:port` for IPv6.
class SyncAddress {
  const SyncAddress(this.host, [this.port = defaultPort]);

  static const defaultPort = 47800;
  static final _host = RegExp(r'^[A-Za-z0-9.-]{1,253}$');

  /// Null when [text] is not an address. The port may be left out.
  static SyncAddress? tryParse(String text) {
    var host = text.trim();
    var port = defaultPort;
    final bracket = RegExp(r'^\[(.+)\](?::(\d{1,5}))?$').firstMatch(host);
    final String? portText;
    if (bracket != null) {
      host = bracket[1]!;
      portText = bracket[2];
      if (InternetAddress.tryParse(host)?.type != InternetAddressType.IPv6) {
        return null;
      }
    } else if (InternetAddress.tryParse(host)?.type ==
        InternetAddressType.IPv6) {
      portText = null;
    } else {
      final plain = RegExp(r'^([^:]+)(?::(\d{1,5}))?$').firstMatch(host);
      if (plain == null || !_host.hasMatch(plain[1]!)) return null;
      host = plain[1]!;
      portText = plain[2];
    }
    if (portText != null) port = int.parse(portText);
    if (port < 1 || port > 65535) return null;
    return SyncAddress(host, port);
  }

  final String host;
  final int port;

  bool get isLiteral => InternetAddress.tryParse(host) != null;

  @override
  bool operator ==(Object other) =>
      other is SyncAddress && other.host == host && other.port == port;

  @override
  int get hashCode => Object.hash(host, port);

  @override
  String toString() => host.contains(':') ? '[$host]:$port' : '$host:$port';
}

/// The private IPv4 addresses of this device, those another device is most
/// likely to reach first.
Future<List<SyncAddress>> localAddresses(int port) async {
  final interfaces = await NetworkInterface.list(
    type: InternetAddressType.IPv4,
  );
  return rankAddresses([
    for (final interface in interfaces)
      for (final address in interface.addresses)
        (interface.name, address.address),
  ], port);
}

/// Keeps the private ones among [found], pairs of an interface name and an
/// address, and puts the bridges of containers and virtual machines last.
List<SyncAddress> rankAddresses(List<(String, String)> found, int port) {
  final virtual = RegExp(
    r'^(docker|podman|cni|br-|veth|virbr|vmnet|vboxnet|vEthernet|tun|tap)',
    caseSensitive: false,
  );
  final private = [
    for (final (name, address) in found)
      if (isPrivateIPv4(address)) (name, SyncAddress(address, port)),
  ];
  return {
    for (final (name, address) in private)
      if (!virtual.hasMatch(name)) address,
    for (final (name, address) in private)
      if (virtual.hasMatch(name)) address,
  }.toList();
}

bool isPrivateIPv4(String address) {
  final parsed = InternetAddress.tryParse(address);
  if (parsed == null || parsed.type != InternetAddressType.IPv4) return false;
  final [a, b, _, _] = parsed.rawAddress;
  return a == 10 || a == 172 && b >= 16 && b < 32 || a == 192 && b == 168;
}
