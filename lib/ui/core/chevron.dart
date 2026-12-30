import 'package:flutter/material.dart';

import '../../app/lucide.dart';
import '../../app/theme.dart';

class Chevron extends StatelessWidget {
  const Chevron({super.key});
  @override
  Widget build(BuildContext context) =>
      Icon(Lucide.next, size: 18, color: context.colors.outline);
}
