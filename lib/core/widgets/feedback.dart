import 'package:flutter_svg/flutter_svg.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show showCupertinoDialog, CupertinoAlertDialog, CupertinoDialogAction;
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../app/theme/typography.dart';
import '../errors/app_failure.dart';
import 'buttons.dart';

/// Illustrations shipped in assets/illustrations (custom SVGs drawn for هم‌نما).
abstract final class Illustrations {
  static const emptyRooms = 'assets/illustrations/empty_rooms.svg';
  static const noResults = 'assets/illustrations/no_results.svg';
  static const offline = 'assets/illustrations/offline.svg';
  static const expired = 'assets/illustrations/room_expired.svg';
  static const createRoom = 'assets/illustrations/create_room.svg';
  static const premium = 'assets/illustrations/premium.svg';
  static const error = 'assets/illustrations/error.svg';
  static const favorites = 'assets/illustrations/favorites.svg';
  static const chat = 'assets/illustrations/chat.svg';
}

class StateView extends StatelessWidget {
  const StateView({super.key, required this.title, this.message, this.illustration, this.action, this.compact = false});
  final String title;
  final String? message;
  final String? illustration;
  final Widget? action;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return LayoutBuilder(
      builder: (context, c) {
        final artSize = (c.maxWidth * .5).clamp(96.0, compact ? 120.0 : 200.0);
        return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Space.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (illustration != null)
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: .92, end: 1),
                    duration: Motion.slow,
                    curve: Curves.easeOutBack,
                    builder: (context, v, child) => Transform.scale(scale: v, child: child),
                    child: SvgPicture.asset(illustration!, width: artSize, height: artSize, excludeFromSemantics: true),
                  ),
                const SizedBox(height: Space.lg),
                Text(title, style: context.text.titleLarge, textAlign: TextAlign.center),
                if (message != null) ...[
                  const SizedBox(height: Space.xs),
                  Text(message!, style: context.text.bodyMedium?.copyWith(color: p.textSecondary), textAlign: TextAlign.center),
                ],
                if (action != null) ...[const SizedBox(height: Space.lg), action!],
              ],
            ),
          ),
        );
      },
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, this.onRetry, this.compact = false});
  final Object error;
  final VoidCallback? onRetry;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final f = error is AppFailure ? error as AppFailure : AppFailure.unknown;
    return StateView(
      compact: compact,
      illustration: f.isNetwork ? Illustrations.offline : Illustrations.error,
      title: f.isNetwork ? 'اتصال برقرار نیست' : 'مشکلی پیش آمد',
      message: f.message,
      action: onRetry == null ? null : AppButton.outline(label: 'تلاش دوباره', icon: FLucideIcons.rotateCw, expand: false, onPressed: onRetry),
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.label});
  final String? label;

  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(
      label: label ?? 'در حال بارگذاری',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const BrandSpinner(),
          if (label != null) ...[const SizedBox(height: Space.sm), Text(label!, style: context.text.bodyMedium)],
        ],
      ),
    ),
  );
}

/// Animated brand loader: two overlapping frames orbiting (the "watching together" mark).
class BrandSpinner extends StatefulWidget {
  const BrandSpinner({super.key, this.size = 36});
  final double size;

  @override
  State<BrandSpinner> createState() => _BrandSpinnerState();
}

class _BrandSpinnerState extends State<BrandSpinner> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SizedBox.square(
      dimension: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = Curves.easeInOut.transform((_c.value * 2) % 1);
          final forward = _c.value < .5;
          final shift = widget.size * .18 * (forward ? t : 1 - t);
          Widget frame(Color c, double dx) => Transform.translate(
            offset: Offset(dx, 0),
            child: Container(
              width: widget.size * .55,
              height: widget.size * .55,
              decoration: BoxDecoration(border: Border.all(color: c, width: widget.size * .09), borderRadius: BorderRadius.circular(widget.size * .14)),
            ),
          );
          return Stack(alignment: Alignment.center, children: [frame(p.link, shift), frame(p.primary, -shift)]);
        },
      ),
    );
  }
}

void showAppToast(BuildContext context, String message, {bool error = false, bool success = false}) {
  final p = context.palette;
  try {
    showFToast(
      context: context,
      title: Text(message),
      icon: Icon(error ? FLucideIcons.circleAlert : (success ? FLucideIcons.circleCheck : FLucideIcons.info), color: error ? p.danger : (success ? p.success : p.link)),
      duration: const Duration(seconds: 3),
    );
  } catch (_) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(message)));
  }
}

void showFailure(BuildContext context, Object e) => showAppToast(context, e is AppFailure ? e.message : AppFailure.unknown.message, error: true);

/// iOS alert: title, message, cancel on one side and the action (red when destructive) on the other.
Future<bool> confirm(BuildContext context, {required String title, required String message, String confirmLabel = 'تأیید', bool destructive = false}) async {
  final r = await showCupertinoDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => CupertinoAlertDialog(
      title: Text(title, style: const TextStyle(fontFamily: AppType.family, fontWeight: FontWeight.w700)),
      content: Padding(padding: const EdgeInsets.only(top: 4), child: Text(message, style: const TextStyle(fontFamily: AppType.family, fontSize: 13.5, height: 1.6))),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('انصراف', style: TextStyle(fontFamily: AppType.family)),
        ),
        CupertinoDialogAction(
          isDefaultAction: !destructive,
          isDestructiveAction: destructive,
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(confirmLabel, style: const TextStyle(fontFamily: AppType.family, fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Modal sheet that follows the keyboard, respects safe areas and never exceeds 90% of the screen.
Future<T?> showAppSheet<T>(BuildContext context, {String? title, required WidgetBuilder builder, bool scrollable = true}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    builder: (ctx) {
      final p = ctx.palette;
      return AnimatedPadding(
        duration: Motion.fast,
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * .9),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: Space.xs),
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: p.divider, borderRadius: Radii.pill))),
              if (title != null) Padding(padding: const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.lg, Space.xs), child: Text(title, style: ctx.text.titleLarge)),
              Flexible(child: scrollable ? SingleChildScrollView(child: builder(ctx)) : builder(ctx)),
            ],
          ),
        ),
      );
    },
  );
}
