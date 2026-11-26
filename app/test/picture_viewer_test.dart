import 'package:anfilada/core/models.dart';
import 'package:anfilada/design/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

const _picture = Picture(
  asset: 'assets/pictures/rembrandt-flora.jpg',
  caption: 'Flora, 1634',
  author: 'Rembrandt',
  license: 'Public domain',
  sourceUrl: 'https://example.org/flora',
);

void main() {
  testWidgets('opening a quiz picture keeps its answer caption hidden',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home:
          Scaffold(body: PictureBanner(picture: _picture, showCaption: false)),
    ));
    await tester.tap(find.byType(PictureBanner));
    await tester.pumpAndSettle();

    expect(find.byType(PictureViewer), findsOneWidget);
    expect(find.text(_picture.caption), findsNothing);
    expect(find.text('Rembrandt · Public domain'), findsOneWidget);
  });

  testWidgets('opening a gallery picture still shows its caption',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: PictureBanner(picture: _picture)),
    ));
    await tester.tap(find.byType(PictureBanner));
    await tester.pumpAndSettle();

    expect(
        find.descendant(
            of: find.byType(PictureViewer),
            matching: find.text(_picture.caption)),
        findsOneWidget);
  });
}
