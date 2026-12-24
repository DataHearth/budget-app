import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pecule/app/bank_return.dart';
import 'package:pecule/import/bank_sync.dart';
import 'package:pecule/l10n/l10n.dart';

void main() {
  final client = HttpClient();
  tearDownAll(client.close);

  Future<(int, String)> get(String url, {String method = 'GET'}) async {
    final request = await client.openUrl(method, Uri.parse(url));
    final response = await request.close();
    return (response.statusCode, await utf8.decodeStream(response));
  }

  Future<BankReturnListener> open() async {
    final listener = (await BankReturnListener.open(
      Uri.parse('http://localhost:0/bank'),
      state: 'mine',
    ))!;
    addTearDown(listener.close);
    return listener;
  }

  test('the answer of the bank is kept, and the browser told', () async {
    final listener = await open();
    final base = 'http://localhost:${listener.port}/bank';
    final (status, page) = await get('$base?code=abc%2B1&state=mine');
    expect(status, 200);
    expect(page, contains(l10n.bankPageGranted));
    expect((await listener.arrived).queryParameters['code'], 'abc+1');
  });

  test('a refusal is an answer too', () async {
    final listener = await open();
    final (_, page) = await get(
      'http://127.0.0.1:${listener.port}/bank'
      '?error=access_denied&error_description=%3Cb%3E&state=mine',
    );
    expect(page, contains(const HtmlEscape().convert(l10n.bankPageDenied)));
    expect(page, isNot(contains('<b>')));
    expect((await listener.arrived).queryParameters['error'], 'access_denied');
  });

  test('what is not the answer awaited is turned away', () async {
    final listener = await open();
    final base = 'http://127.0.0.1:${listener.port}';
    var arrived = false;
    listener.arrived.then((_) => arrived = true).ignore();
    for (final other in [
      '/favicon.ico',
      '/bank',
      '/bank?code=abc',
      '/bank?code=abc&state=other',
      '/bank?error=access_denied',
      '/elsewhere?code=abc&state=mine',
    ]) {
      expect((await get('$base$other')).$1, 404, reason: other);
    }
    expect(
      (await get('$base/bank?code=abc&state=mine', method: 'POST')).$1,
      404,
    );
    expect(arrived, isFalse);
  });

  test('nothing listens once closed, nor for an address elsewhere', () async {
    final listener = await open();
    final port = listener.port;
    await listener.close();
    await expectLater(
      get('http://127.0.0.1:$port/bank'),
      throwsA(isA<SocketException>()),
    );
    expect(
      await BankReturnListener.open(
        Uri.parse('https://example.org/retour'),
        state: 'mine',
      ),
      isNull,
    );
  });

  test('a port already taken leaves the address to paste', () async {
    final taken = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(taken.close);
    expect(
      await BankReturnListener.open(
        Uri.parse('http://localhost:${taken.port}/bank'),
        state: 'mine',
      ),
      isNull,
    );
  });

  test('an application set without an address comes back here', () {
    expect(
      BankAppSettings.fromJson({'redirectUrl': ''}).redirectUrl,
      bankReturnRelay,
    );
    final here = Uri.parse(localBankReturn);
    expect(localReturn(Uri.parse(bankReturnRelay)), here);
    expect(localReturn(here), here);
    for (final elsewhere in [
      'http://example.org:80/bank',
      'http://localhost/bank',
      'https://example.org/pecule/bank/',
      '$bankReturnRelay?to=elsewhere',
    ]) {
      expect(localReturn(Uri.parse(elsewhere)), isNull, reason: elsewhere);
    }
  });

  test('the published page leads where the app waits', () {
    final page = File('docs/bank/index.html').readAsStringSync();
    expect(page, contains("location.replace('$localBankReturn' + "));
  });
}
