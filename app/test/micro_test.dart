import 'package:eri/theme/eri_theme.dart';
import 'package:eri/theme/micro.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// lib/theme/micro.dart: React Bits micro-interactions with Apple's fluid rules (springs, flicks, rubber-banding).
Widget host(Widget child, {bool reduce = false}) => MaterialApp(
  theme: eriTheme(),
  home: Builder(
    // keep the real gesture settings; only switch reduced motion
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
      child: Scaffold(
        body: Center(child: SizedBox(width: 300, child: child)),
      ),
    ),
  ),
);

// a ticker takes its start time from the first frame after it starts, so give the toast's entrance a frame
Future<void> enter(WidgetTester t) async {
  await t.pump();
  await t.pump();
  await t.pump(const Duration(milliseconds: 600));
}

void main() {
  group('Rubber Segment', () {
    Widget seg(ValueNotifier<bool> week, {bool reduce = false}) => host(
      ValueListenableBuilder<bool>(
        valueListenable: week,
        builder: (_, w, _) => RubberSegment<bool>(
          segments: const [(false, 'Today'), (true, 'This week')],
          value: w,
          onChanged: (v) => week.value = v,
        ),
      ),
      reduce: reduce,
    );

    double thumbLeft(WidgetTester t) => t
        .widget<Positioned>(
          find.descendant(of: find.byType(RubberSegment<bool>), matching: find.byType(Positioned)).first,
        )
        .left!;

    testWidgets('tap a segment: it changes and the thumb springs there', (t) async {
      final week = ValueNotifier(false);
      await t.pumpWidget(seg(week));
      expect(thumbLeft(t), 0);
      await t.tap(find.text('This week'));
      await t.pumpAndSettle();
      expect(week.value, isTrue);
      expect(thumbLeft(t), closeTo(146, 1)); // (300 − 8) / 2
    });

    testWidgets('a short drag springs back; a flick carries to the next segment', (t) async {
      final week = ValueNotifier(false);
      await t.pumpWidget(seg(week));
      await t.timedDrag(find.text('Today'), const Offset(30, 0), const Duration(milliseconds: 800)); // slow, short
      await t.pumpAndSettle();
      expect(week.value, isFalse);
      expect(thumbLeft(t), closeTo(0, 1));
      // short but fast: the flick is projected past halfway, so it carries on
      await t.timedDrag(find.text('Today'), const Offset(60, 0), const Duration(milliseconds: 50));
      await t.pumpAndSettle();
      expect(week.value, isTrue);
    });

    testWidgets('reduced motion: the thumb jumps, no spring', (t) async {
      final week = ValueNotifier(false);
      await t.pumpWidget(seg(week, reduce: true));
      await t.tap(find.text('This week'));
      await t.pump();
      expect(thumbLeft(t), closeTo(146, 1));
    });
  });

  group('Squish Switch', () {
    Widget sw(ValueNotifier<bool> on, {bool enabled = true}) => host(
      Center(
        child: ValueListenableBuilder<bool>(
          valueListenable: on,
          builder: (_, v, _) => SquishSwitch(value: v, onChanged: enabled ? (n) => on.value = n : null),
        ),
      ),
    );

    testWidgets('tap flips it; dragging the thumb across flips it back; across and back springs home', (t) async {
      final on = ValueNotifier(false);
      await t.pumpWidget(sw(on));
      await t.tap(find.byType(SquishSwitch));
      await t.pumpAndSettle();
      expect(on.value, isTrue);

      await t.timedDrag(find.byType(SquishSwitch), const Offset(-30, 0), const Duration(milliseconds: 300));
      await t.pumpAndSettle();
      expect(on.value, isFalse);

      // drag the thumb across and back, pause, let go: it springs home (a wiggle under the slop would be a tap)
      final g = await t.startGesture(t.getCenter(find.byType(SquishSwitch)));
      for (var i = 0; i < 5; i++) {
        await g.moveBy(const Offset(5, 0));
        await t.pump(const Duration(milliseconds: 16));
      }
      for (var i = 0; i < 5; i++) {
        await g.moveBy(const Offset(-5, 0));
        await t.pump(const Duration(milliseconds: 16));
      }
      await t.pump(const Duration(milliseconds: 300)); // still
      await g.up();
      await t.pumpAndSettle();
      expect(on.value, isFalse);
    });

    testWidgets('disabled: taps do nothing', (t) async {
      final on = ValueNotifier(false);
      await t.pumpWidget(sw(on, enabled: false));
      await t.tap(find.byType(SquishSwitch));
      await t.pumpAndSettle();
      expect(on.value, isFalse);
    });
  });

  group('toast with a fuse', () {
    Future<BuildContext> pumpHost(WidgetTester t) async {
      late BuildContext ctx;
      await t.pumpWidget(
        host(
          Builder(
            builder: (c) {
              ctx = c;
              return const SizedBox();
            },
          ),
        ),
      );
      return ctx;
    }

    testWidgets('Undo runs the undo and the toast leaves', (t) async {
      final ctx = await pumpHost(t);
      var undone = 0;
      showEriToast(ctx, 'Logged: Ankara gown', onUndo: () => undone++);
      await enter(t); // the fuse keeps burning, so don't wait to settle
      expect(find.text('Logged: Ankara gown'), findsOneWidget);
      await t.tap(find.text('Undo'));
      await t.pumpAndSettle();
      expect(undone, 1);
      expect(find.text('Logged: Ankara gown'), findsNothing);
    });

    testWidgets('swipe down dismisses it (the way it came in); nothing is undone', (t) async {
      final ctx = await pumpHost(t);
      var undone = 0;
      showEriToast(ctx, 'Logged: Adire', onUndo: () => undone++);
      await enter(t);
      await t.fling(find.text('Logged: Adire'), const Offset(0, 120), 1500);
      await t.pumpAndSettle();
      expect(find.text('Logged: Adire'), findsNothing);
      expect(undone, 0);
    });

    testWidgets('when the fuse burns out the toast goes on its own', (t) async {
      final ctx = await pumpHost(t);
      showEriToast(ctx, 'Logged: Cap', onUndo: () {}, duration: const Duration(seconds: 2));
      await enter(t);
      expect(find.text('Logged: Cap'), findsOneWidget);
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();
      expect(find.text('Logged: Cap'), findsNothing);
    });
  });

  testWidgets('Status Mark goes from checking to the verdict in place', (t) async {
    final state = ValueNotifier(MarkState.working);
    await t.pumpWidget(
      host(
        ValueListenableBuilder<MarkState>(
          valueListenable: state,
          builder: (_, s, _) => StatusMark(state: s, color: EriColors.landed),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Checking'), findsOneWidget);
    state.value = MarkState.good;
    await t.pumpAndSettle();
    expect(find.bySemanticsLabel('Landed'), findsOneWidget);
  });
}
