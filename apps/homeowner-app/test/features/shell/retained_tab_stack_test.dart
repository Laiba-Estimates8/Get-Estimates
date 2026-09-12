import 'package:app/features/shell/presentation/widgets/retained_tab_stack.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Probe extends StatefulWidget {
  const _Probe(this.onMount, {super.key});
  final VoidCallback onMount;
  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  var count = 0;
  @override
  void initState() {
    super.initState();
    widget.onMount();
  }

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => setState(() => count++),
    child: Text('$count:${TickerMode.valuesOf(context).enabled}'),
  );
}

void main() {
  testWidgets(
    'mounts only visited tabs and retains state with hidden tickers off',
    (tester) async {
      final mounts = [0, 0, 0, 0];
      Widget shell(int index) => MaterialApp(
        home: RetainedTabStack(
          index: index,
          children: [
            for (var i = 0; i < 4; i++)
              _Probe(() => mounts[i]++, key: ValueKey(i)),
          ],
        ),
      );
      await tester.pumpWidget(shell(2));
      expect(mounts, [0, 0, 1, 0]);
      await tester.tap(find.byType(TextButton));
      await tester.pump();
      expect(find.text('1:true'), findsOneWidget);
      await tester.pumpWidget(shell(0));
      expect(mounts, [1, 0, 1, 0]);
      expect(find.text('1:false', skipOffstage: false), findsOneWidget);
      await tester.pumpWidget(shell(2));
      expect(mounts, [1, 0, 1, 0]);
      expect(find.text('1:true'), findsOneWidget);
    },
  );
}
