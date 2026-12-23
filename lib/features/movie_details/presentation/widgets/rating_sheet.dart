import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/buttons.dart';
import '../../../../core/widgets/feedback.dart';

Future<int?> showRatingSheet(BuildContext context, {int? initial}) => showAppSheet<int>(context, title: 'امتیاز شما', builder: (_) => _RatingBody(initial: initial ?? 7));

class _RatingBody extends StatefulWidget {
  const _RatingBody({required this.initial});
  final int initial;

  @override
  State<_RatingBody> createState() => _RatingBodyState();
}

class _RatingBodyState extends State<_RatingBody> {
  late int _v = widget.initial;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.xl),
      child: Column(
        children: [
          Text(Fa.digits(_v), style: context.text.displayLarge?.copyWith(color: p.gold)),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Wrap(
              alignment: WrapAlignment.center,
              children: [
                for (var i = 1; i <= 10; i++)
                  IconButton(
                    tooltip: Fa.digits(i),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() => _v = i);
                    },
                    icon: Icon(FLucideIcons.star, color: i <= _v ? p.gold : p.surfaceHighest, size: 26),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Space.md),
          AppButton(label: 'ثبت امتیاز', onPressed: () => Navigator.of(context).pop(_v)),
        ],
      ),
    );
  }
}
