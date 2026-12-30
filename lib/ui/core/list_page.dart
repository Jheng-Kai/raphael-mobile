import 'package:flutter/material.dart';

import '../../app/theme.dart';

class ListPage extends StatelessWidget {
  const ListPage({
    super.key,
    required this.bar,
    required this.children,
    this.padding = const EdgeInsets.all(gutter),
  });
  final PreferredSizeWidget bar;
  final List<Widget> children;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Scaffold(
    extendBodyBehindAppBar: true,
    appBar: bar,
    body: Builder(
      builder: (context) => SingleChildScrollView(
        padding: padding + MediaQuery.paddingOf(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
}
