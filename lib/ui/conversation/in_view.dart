import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'conversation_model.dart';

final pages = RouteObserver<PageRoute<void>>();

class InView extends StatefulWidget {
  const InView({super.key, required this.child});
  final Widget child;
  @override
  State<InView> createState() => _InViewState();
}

class _InViewState extends State<InView> with RouteAware {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.of(context) case final PageRoute<void> page) {
      pages.subscribe(this, page);
    }
  }

  @override
  void didPushNext() => context.read<ConversationModel>().leave();
  @override
  void didPop() => context.read<ConversationModel>().leave();
  @override
  void didPopNext() => scheduleMicrotask(() {
    if (mounted) context.read<ConversationModel>().resume();
  });

  @override
  void dispose() {
    pages.unsubscribe(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
