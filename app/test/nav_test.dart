import 'package:eri/theme/glass.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _tabs = [
  EriTab(Icons.today_outlined, Icons.today, 'Today'),
  EriTab(Icons.inventory_2_outlined, Icons.inventory_2, 'Products'),
  EriTab(Icons.receipt_outlined, Icons.receipt, 'Orders'),
];

class _Host extends StatefulWidget {
  const _Host({this.reduce = false});
  final bool reduce;
  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  int index = 0;
  final picks = <int>[];
  @override
  Widget build(BuildContext context) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(size: const Size(390, 800), disableAnimations: widget.reduce),
      child: Scaffold(
        body: Text('page $index'),
        bottomNavigationBar: LiquidGlassNav(
          tabs: _tabs,
          index: index,
          onSelect: (i) => setState(() {
            picks.add(i);
            index = i;
          }),
        ),
      ),
    ),
  );
}

Offset thumbCenter(WidgetTester t) => t.getCenter(find.byKey(const ValueKey('nav-thumb')));

void main() {
  testWidgets('drag the thumb past halfway → snaps to the next tab', (tester) async {
    await tester.pumpWidget(const _Host());
    final s = tester.state<_HostState>(find.byType(_Host));
    final from = thumbCenter(tester);
    final tabW = tester.getSize(find.byKey(const ValueKey('nav-thumb'))).width;

    final g = await tester.startGesture(from);
    for (var i = 0; i < 10; i++) {
      await g.moveBy(Offset(tabW * 0.06, 0)); // 0.6 of a tab, slowly (no flick)
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(thumbCenter(tester).dx, closeTo(from.dx + tabW * 0.6, 2)); // follows the finger 1:1
    await g.up();
    await tester.pumpAndSettle();
    expect(s.picks, [1]);
    expect(find.text('page 1'), findsOneWidget);
    expect(thumbCenter(tester).dx, closeTo(from.dx + tabW, 1)); // landed exactly on the tab
  });

  testWidgets('a short drag springs back; a quick flick carries it on', (tester) async {
    await tester.pumpWidget(const _Host());
    final s = tester.state<_HostState>(find.byType(_Host));
    final from = thumbCenter(tester);
    final tabW = tester.getSize(find.byKey(const ValueKey('nav-thumb'))).width;

    final g = await tester.startGesture(from);
    for (var i = 0; i < 4; i++) {
      await g.moveBy(Offset(tabW * 0.05, 0));
      await tester.pump(const Duration(milliseconds: 60));
    }
    await g.up();
    await tester.pumpAndSettle();
    expect(s.picks, isEmpty);
    expect(thumbCenter(tester).dx, closeTo(from.dx, 1));

    await tester.fling(find.byKey(const ValueKey('nav-thumb')), Offset(tabW * 0.4, 0), 2500);
    await tester.pumpAndSettle();
    expect(s.picks, isNotEmpty);
    expect(s.index, greaterThan(0));
  });

  testWidgets('tap jumps to a tab; past the ends it only rubber-bands', (tester) async {
    await tester.pumpWidget(const _Host());
    final s = tester.state<_HostState>(find.byType(_Host));
    await tester.tap(find.text('Orders'));
    await tester.pumpAndSettle();
    expect(s.picks, [2]);
    expect(tester.getSemantics(find.bySemanticsLabel('Orders')), isSemantics(label: 'Orders', isSelected: true));

    final at = thumbCenter(tester);
    final g = await tester.startGesture(at);
    await g.moveBy(const Offset(400, 0)); // way past the last tab
    await tester.pump();
    final tabW = tester.getSize(find.byKey(const ValueKey('nav-thumb'))).width;
    expect(thumbCenter(tester).dx - at.dx, lessThan(tabW * 0.5)); // resisted, never half a tab
    await g.up();
    await tester.pumpAndSettle();
    expect(s.index, 2);
    expect(thumbCenter(tester).dx, closeTo(at.dx, 1));
  });

  testWidgets('reduced motion: the thumb jumps, no spring', (tester) async {
    await tester.pumpWidget(const _Host(reduce: true));
    final from = thumbCenter(tester);
    final tabW = tester.getSize(find.byKey(const ValueKey('nav-thumb'))).width;
    await tester.tap(find.text('Products'));
    await tester.pump();
    expect(thumbCenter(tester).dx, closeTo(from.dx + tabW, 1));
  });
}
