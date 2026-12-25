import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wedding_halls_app/presentation/widgets/brand_intro.dart';
import 'package:wedding_halls_app/presentation/widgets/brand_mark.dart';

Widget wrap(Widget child, {bool reduceMotion = false}) => MaterialApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
          child: child,
        ),
      ),
    );

void main() {
  testWidgets('the intro plays the mark then hands off to the app', (tester) async {
    var done = false;
    await tester.pumpWidget(wrap(BrandIntro(onDone: () => done = true)));

    expect(find.byType(BrandMark), findsOneWidget);
    expect(done, isFalse, reason: 'must not hand off before the animation runs');

    await tester.pump();
    await tester.pump(BrandIntro.total + const Duration(milliseconds: 50));
    await tester.pump();
    expect(done, isTrue);
  });

  testWidgets('a pinned frame renders the mark and never hands off', (tester) async {
    var done = false;
    await tester.pumpWidget(wrap(BrandIntro(freezeAt: 0.6, onDone: () => done = true)));
    await tester.pump(BrandIntro.total * 2);

    expect(find.byType(BrandMark), findsOneWidget);
    expect(done, isFalse);
  });

  testWidgets('reduced motion skips the intro', (tester) async {
    var done = false;
    await tester.pumpWidget(
      wrap(BrandIntro(onDone: () => done = true), reduceMotion: true),
    );
    await tester.pump();
    await tester.pump();
    expect(done, isTrue);
  });
}
