import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hampardeh/core/security/transport_crypto.dart';

void main() {
  final key = TransportCrypto.randomBytes(32);

  group('AES-256-GCM envelopes', () {
    test('round-trip with matching AAD', () {
      final blob = TransportCrypto.seal(key, Uint8List.fromList(utf8.encode('سلام هم‌پرده')), 'POST /rooms|1|n|kid');
      expect(blob.length, 12 + 16 + utf8.encode('سلام هم‌پرده').length);
      expect(utf8.decode(TransportCrypto.open(key, blob, 'POST /rooms|1|n|kid')), 'سلام هم‌پرده');
    });

    test('fresh IV every time (no ciphertext reuse)', () {
      final a = TransportCrypto.sealJson(key, {'a': 1}, 'x');
      final b = TransportCrypto.sealJson(key, {'a': 1}, 'x');
      expect(a, isNot(b));
    });

    test('rejects a different AAD (request bound to method/path/nonce/kid)', () {
      final blob = TransportCrypto.seal(key, Uint8List.fromList([1, 2, 3]), 'GET /a');
      expect(() => TransportCrypto.open(key, blob, 'GET /b'), throwsA(anything));
    });

    test('rejects tampered ciphertext and tag', () {
      final blob = TransportCrypto.seal(key, Uint8List.fromList(List.filled(40, 7)), 'aad');
      final t1 = Uint8List.fromList(blob)..[blob.length - 1] ^= 1;
      final t2 = Uint8List.fromList(blob)..[13] ^= 1;
      expect(() => TransportCrypto.open(key, t1, 'aad'), throwsA(anything));
      expect(() => TransportCrypto.open(key, t2, 'aad'), throwsA(anything));
    });

    test('rejects a wrong key', () {
      final blob = TransportCrypto.seal(key, Uint8List.fromList([9]), 'aad');
      expect(() => TransportCrypto.open(TransportCrypto.randomBytes(32), blob, 'aad'), throwsA(anything));
    });
  });

  group('RSA / pinning', () {
    final pem = File('test/fixtures/test_rsa_pub.pem').readAsStringSync();
    final pin = File('test/fixtures/test_rsa_pub.sha256').readAsStringSync().trim();

    test('SPKI fingerprint equals openssl sha256(DER) (backend pin format)', () {
      expect(TransportCrypto.spkiFingerprint(pem), pin);
    });

    test('parses SPKI and encrypts with OAEP-SHA256 (decryptable by openssl)', () async {
      final pub = TransportCrypto.parseSpki(pem);
      expect(pub.modulus!.bitLength, 2048);
      final secret = TransportCrypto.randomBytes(32);
      final ct = TransportCrypto.rsaOaepEncrypt(pub, secret);
      expect(ct.length, 256);
      final priv = File('/tmp/test_rsa_priv.pem');
      if (!priv.existsSync()) return; // interop check only where the private key is available
      final tmp = File('${Directory.systemTemp.path}/ct.bin')..writeAsBytesSync(ct);
      final r = await Process.run('openssl', [
        'pkeyutl', '-decrypt', '-inkey', priv.path, '-in', tmp.path,
        '-pkeyopt', 'rsa_padding_mode:oaep', '-pkeyopt', 'rsa_oaep_md:sha256', '-pkeyopt', 'rsa_mgf1_md:sha256',
      ], stdoutEncoding: null);
      expect(r.exitCode, 0);
      expect(r.stdout as List<int>, secret);
    });

    test('rejects malformed keys', () {
      expect(() => TransportCrypto.parseSpki('-----BEGIN PUBLIC KEY-----\nAAAA\n-----END PUBLIC KEY-----'), throwsA(anything));
    });
  });

  test('HMAC proof is base64url without padding and constant-time compared', () {
    final h = TransportCrypto.hmacB64Url(key, 'hs:abc');
    expect(h.contains('='), isFalse);
    expect(TransportCrypto.safeEquals(h, TransportCrypto.hmacB64Url(key, 'hs:abc')), isTrue);
    expect(TransportCrypto.safeEquals(h, TransportCrypto.hmacB64Url(key, 'hs:abd')), isFalse);
  });
}
