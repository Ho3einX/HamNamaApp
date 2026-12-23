import 'package:flutter_test/flutter_test.dart';
import 'package:hampardeh/core/config/app_config.dart';
import 'package:hampardeh/core/services/deep_links.dart';

void main() {
  const t = 'AbCdEfGhIjKlMnOpQrStUvWxYz012345';

  test('parses https app links on the configured host', () {
    expect(InviteLinks.tokenFrom(Uri.parse('https://${AppConfig.deepLinkHost}/room/$t')), t);
    expect(InviteLinks.tokenFrom(Uri.parse('https://www.${AppConfig.deepLinkHost}/room/$t')), t);
  });

  test('parses the custom scheme fallback', () {
    expect(InviteLinks.tokenFrom(Uri.parse('hampardeh://room/$t')), t);
  });

  test('rejects other hosts, schemes, paths and malformed tokens', () {
    expect(InviteLinks.tokenFrom(Uri.parse('https://evil.example/room/$t')), isNull);
    expect(InviteLinks.tokenFrom(Uri.parse('http://${AppConfig.deepLinkHost}/room/$t')), isNull);
    expect(InviteLinks.tokenFrom(Uri.parse('https://${AppConfig.deepLinkHost}/rooms/$t')), isNull);
    expect(InviteLinks.tokenFrom(Uri.parse('https://${AppConfig.deepLinkHost}/room/short')), isNull);
    expect(InviteLinks.tokenFrom(Uri.parse('https://${AppConfig.deepLinkHost}/room/$t/extra')), isNull);
    expect(InviteLinks.tokenFrom(Uri.parse('hampardeh://room/<script>')), isNull);
  });

  test('invite link format', () {
    expect(AppConfig.inviteLink(t), 'https://${AppConfig.deepLinkHost}/room/$t');
  });
}
