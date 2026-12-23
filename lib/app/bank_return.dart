import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../import/bank_api.dart';
import '../import/bank_sync.dart';
import '../l10n/l10n.dart';

/// Waits on this device for the browser an authorisation sends back, so that
/// the user has no address to copy. Reached from this device alone, and open
/// only while a bank is being connected.
class BankReturnListener {
  BankReturnListener._(this._servers, this._path, this._state) {
    for (final server in _servers) {
      server.listen(_answer, onError: (_) {});
    }
  }

  /// Null when [redirect] leads elsewhere than to this device, or when its
  /// port is taken: the user then pastes the address.
  static Future<BankReturnListener?> open(
    Uri redirect, {
    required String state,
  }) async {
    if (!isLocalReturn(redirect)) return null;
    final HttpServer server;
    try {
      server = await HttpServer.bind(
        InternetAddress.loopbackIPv4,
        redirect.port,
      );
    } on SocketException {
      return null;
    }
    // Browsers may take « localhost » for the IPv6 address first.
    HttpServer? server6;
    try {
      server6 = await HttpServer.bind(
        InternetAddress.loopbackIPv6,
        server.port,
      );
    } on SocketException {
      server6 = null;
    }
    return BankReturnListener._([server, ?server6], redirect.path, state);
  }

  final List<HttpServer> _servers;
  final String _path;
  final String _state;
  final _arrived = Completer<Uri>();

  int get port => _servers.first.port;

  /// The address the browser came back to. Never completes if it does not.
  Future<Uri> get arrived => _arrived.future;

  Future<void> close() async {
    for (final server in _servers) {
      await server.close();
    }
  }

  Future<void> _answer(HttpRequest request) async {
    final uri = request.uri;
    // Any page open in the browser can call this address: only the bank's
    // answer knows the state.
    final back =
        request.method == 'GET' &&
            uri.path == _path &&
            uri.queryParameters['state'] == _state
        ? readBankReturn('$uri', state: _state)
        : null;
    final response = request.response;
    if (back == null) {
      response.statusCode = HttpStatus.notFound;
    } else {
      response.headers
        ..contentType = ContentType.html
        ..set(HttpHeaders.cacheControlHeader, 'no-store')
        ..set('Referrer-Policy', 'no-referrer');
      response.write(_page(granted: back is BankCode));
    }
    try {
      await response.close();
    } on IOException {
      // The browser left before the page; what it brought is here all the same.
    }
    if (back != null && !_arrived.isCompleted) _arrived.complete(uri);
  }
}

String _page({required bool granted}) {
  final escape = const HtmlEscape().convert;
  final title = escape(granted ? l10n.bankPageGranted : l10n.bankPageDenied);
  return '''
<!doctype html>
<html lang="${l10n.localeName}">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width">
<title>$title</title>
<style>
  body { font: 16px/1.5 system-ui, sans-serif; color-scheme: light dark;
    max-width: 26rem; margin: 20vh auto 0; padding: 0 1.5rem; text-align: center }
  h1 { font-size: 1.35rem }
</style>
<h1>$title</h1>
<p>${escape(l10n.bankPageBack)}</p>
</html>
''';
}

/// Overridden in tests, which stand in for the browser.
final bankReturnProvider =
    Provider<
      Future<BankReturnListener?> Function(
        Uri redirect, {
        required String state,
      })
    >((ref) => BankReturnListener.open);
