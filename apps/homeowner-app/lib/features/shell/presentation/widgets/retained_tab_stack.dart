import 'package:flutter/material.dart';

/// Mounts a tab on first visit, then retains its state on subsequent visits.
class RetainedTabStack extends StatefulWidget {
  const RetainedTabStack({
    super.key,
    required this.index,
    required this.children,
  });

  final int index;
  final List<Widget> children;

  @override
  State<RetainedTabStack> createState() => _RetainedTabStackState();
}

class _RetainedTabStackState extends State<RetainedTabStack> {
  final Set<int> _visited = {};

  @override
  Widget build(BuildContext context) {
    _visited.add(widget.index);
    return IndexedStack(
      index: widget.index,
      sizing: StackFit.expand,
      children: [
        for (var index = 0; index < widget.children.length; index++)
          TickerMode(
            enabled: index == widget.index,
            child: _visited.contains(index)
                ? widget.children[index]
                : const SizedBox.shrink(),
          ),
      ],
    );
  }
}
