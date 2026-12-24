import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocuply/core/constants/app_links.dart';
import 'package:mocuply/services/link_opener.dart';
import 'package:mocuply/views/home/widgets/home_footer.dart';
import 'package:mocuply/views/info/info_page.dart';
import 'package:provider/provider.dart';

class _FakeExternalLinkService implements ExternalLinkService {
  final List<String> opened = [];

  @override
  void open(String url) => opened.add(url);
}

void main() {
  testWidgets('HomeFooter and InfoLinks open URLs through injected ExternalLinkService', (tester) async {
    final links = _FakeExternalLinkService();

    await tester.pumpWidget(
      Provider<ExternalLinkService>.value(
        value: links,
        child: const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                HomeFooter(),
                InfoLinks({'Docs': 'https://example.com/docs'}),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Source on GitHub'));
    await tester.pump();
    expect(links.opened, contains(AppLinks.repo));

    await tester.tap(find.text('Docs'));
    await tester.pumpAndSettle();
    expect(links.opened, contains('https://example.com/docs'));
  });
}
