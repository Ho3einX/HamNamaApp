import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';

/// Shared layout for auth screens: keyboard-safe scroll, brand header, bottom action.
class AuthLayout extends StatelessWidget {
  const AuthLayout({super.key, required this.title, required this.subtitle, required this.child, required this.action, this.leading});
  final String title;
  final String subtitle;
  final Widget child;
  final Widget action;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(leading: leading, automaticallyImplyLeading: leading == null),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, c) => SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(horizontal: Space.lg),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: c.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: Space.md),
                    Align(alignment: AlignmentDirectional.centerStart, child: SvgPicture.asset('assets/brand/mark.svg', width: 48, height: 48, excludeFromSemantics: true)),
                    const SizedBox(height: Space.xl),
                    Text(title, style: context.text.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: Space.xs),
                    Text(subtitle, style: context.text.bodyMedium?.copyWith(color: p.textMuted)),
                    const SizedBox(height: Space.xxl),
                    child,
                    const Spacer(),
                    const SizedBox(height: Space.lg),
                    action,
                    const SizedBox(height: Space.lg),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
