import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';
import '../../../core/layout/responsive.dart';

/// Telegram-style auth page: one plain surface, centered mark, title and hint, and a round "next" FAB
/// ([action], usually a NextFab) that rides above the keyboard.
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
      backgroundColor: p.surface,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(backgroundColor: p.surface, leading: leading, automaticallyImplyLeading: leading == null),
      floatingActionButton: action,
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          // Forms stay phone-width on tablets/desktop (centered) instead of stretching edge to edge.
          padding: EdgeInsets.fromLTRB(Space.xl + context.centeredInset(440), Space.xs, Space.xl + context.centeredInset(440), 96),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 96,
                  height: 96,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(shape: BoxShape.circle, color: p.primary.withValues(alpha: p.isDark ? .18 : .1)),
                  child: SvgPicture.asset('assets/brand/mark.svg', excludeFromSemantics: true),
                ),
              ),
              const SizedBox(height: Space.lg),
              Text(title, style: context.text.headlineSmall, textAlign: TextAlign.center),
              const SizedBox(height: Space.xs),
              Text(subtitle, style: context.text.bodyMedium?.copyWith(color: p.textMuted), textAlign: TextAlign.center),
              const SizedBox(height: Space.xl),
              child,
            ],
          ),
        ),
      ),
    );
  }
}
