import 'dart:io';

import 'discovery.dart';
import 'mdns_discovery.dart';
import 'system_discovery.dart';

/// The [Discovery] of the system this runs on.
///
/// Linux only offers one through Avahi, which is often absent or stopped:
/// Pécule speaks the protocol itself there, whether Avahi runs or not.
Discovery platformDiscovery() =>
    Platform.isLinux ? MdnsDiscovery() : SystemDiscovery();
