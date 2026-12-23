import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/providers.dart';
import '../domain/tutorial_step.dart';
import '../providers.dart';
import 'tutorial_target.dart';

/// Darkens the app except the button of [step], and explains it in a card.
class TutorialOverlay extends ConsumerStatefulWidget {
  const TutorialOverlay({required this.step, super.key});

  final TutorialStep step;

  @override
  ConsumerState<TutorialOverlay> createState() => TutorialOverlayState();
}

class TutorialOverlayState extends ConsumerState<TutorialOverlay> {
  /// Frames to wait for a button of a tab that is opening.
  static const int _maxWait = 10;

  late final TutorialTargets _targets = ref.read(tutorialTargetsProvider);
  Rect? _target;
  bool _revealed = false;
  int _waited = 0;

  /// Lit area, in this widget's coordinates; null when nothing is lit.
  @visibleForTesting
  Rect? get target => _target;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(_follow);
  }

  @override
  void didUpdateWidget(TutorialOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.step == widget.step) return;
    _revealed = false;
    _waited = 0;
  }

  /// Runs after every frame the app draws, without asking for more: the
  /// button moves when the window changes size or the page finishes loading.
  void _follow(Duration _) {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback(_follow);
    var area = _targets.areaOf(widget.step);
    if (area == null && widget.step != TutorialStep.welcome && _waited < _maxWait) {
      _waited++;
      WidgetsBinding.instance.scheduleFrame();
      return;
    }
    if (area != null && !_revealed) {
      _revealed = true;
      _targets.reveal(widget.step);
      area = _targets.areaOf(widget.step);
      WidgetsBinding.instance.scheduleFrame();
    }
    final box = context.findRenderObject();
    if (area != null && box is RenderBox && box.hasSize) {
      final origin = box.localToGlobal(Offset.zero);
      area = area.shift(-origin).inflate(Insets.xs).intersect(Offset.zero & box.size);
      if (area.isEmpty) area = null;
    }
    if (area != _target) setState(() => _target = area);
  }

  Tutorial get _tutorial => ref.read(tutorialProvider.notifier);

  bool get _hasAccounts => ref.read(accountsProvider()).value?.isNotEmpty ?? true;

  void _tapTarget() {
    if (widget.step != TutorialStep.start) return _tutorial.next();
    _leaveTo(_hasAccounts ? Routes.newTransaction() : Routes.newAccount);
  }

  void _primary() {
    if (widget.step == TutorialStep.start && !_hasAccounts) return _leaveTo(Routes.newAccount);
    _tutorial.next();
  }

  void _leaveTo(String route) {
    final router = GoRouter.of(context);
    _tutorial.finish();
    router.push(route);
  }

  @override
  Widget build(BuildContext context) {
    final hasAccounts = ref.watch(accountsProvider()).value?.isNotEmpty ?? true;
    final target = _target;
    final media = MediaQuery.of(context);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): _tutorial.finish,
        const SingleActivator(LogicalKeyboardKey.arrowRight): _primary,
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () {
          if (widget.step != TutorialStep.welcome) _tutorial.back();
        },
      },
      child: FocusScope(
        autofocus: true,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Takes every tap, so the app below does not move.
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTap: () {},
              child: _Scrim(target: target, still: media.disableAnimations),
            ),
            if (target != null)
              Positioned.fromRect(
                rect: target,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTap: _tapTarget,
                ),
              ),
            CustomSingleChildLayout(
              delegate: _CardLayout(target: target, safe: media.padding),
              child: _TutorialCard(
                step: widget.step,
                hasAccounts: hasAccounts,
                onSkip: _tutorial.finish,
                onBack: _tutorial.back,
                onNext: _primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Scrim extends StatelessWidget {
  const _Scrim({required this.target, required this.still});

  final Rect? target;
  final bool still;

  @override
  Widget build(BuildContext context) {
    final shade = Theme.of(context).colorScheme.scrim.withValues(alpha: 0.62);
    final ring = context.finanColors.warning;
    final target = this.target;
    if (target == null) return ColoredBox(color: shade);
    return TweenAnimationBuilder<Rect?>(
      tween: RectTween(end: target),
      duration: still ? Duration.zero : const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      builder: (context, lit, _) => CustomPaint(
        painter: _ScrimPainter(lit ?? target, shade, ring),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _ScrimPainter extends CustomPainter {
  const _ScrimPainter(this.lit, this.shade, this.ring);

  final Rect lit;
  final Color shade;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    final hole = RRect.fromRectAndRadius(lit, const Radius.circular(Radii.md));
    canvas
      ..drawDRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.zero),
        hole,
        Paint()..color = shade,
      )
      ..drawRRect(
        hole,
        Paint()
          ..color = ring
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
  }

  @override
  bool shouldRepaint(_ScrimPainter old) => old.lit != lit || old.shade != shade || old.ring != ring;
}

/// Next to the lit button, on the side with room; in the middle when nothing
/// is lit or no side has room.
class _CardLayout extends SingleChildLayoutDelegate {
  const _CardLayout({required this.target, required this.safe});

  static const double _maxWidth = 360;
  static const double _gap = Insets.md;

  final Rect? target;
  final EdgeInsets safe;

  Rect _room(Size size) => Rect.fromLTRB(
    safe.left + Insets.lg,
    safe.top + Insets.lg,
    size.width - safe.right - Insets.lg,
    size.height - safe.bottom - Insets.lg,
  );

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final room = _room(constraints.biggest);
    return BoxConstraints(
      maxWidth: math.max(0, math.min(_maxWidth, room.width)),
      maxHeight: math.max(0, room.height),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size card) {
    final room = _room(size);
    double fit(double value, double low, double high) => value.clamp(low, math.max(low, high));
    double x(double value) => fit(value, room.left, room.right - card.width);
    double y(double value) => fit(value, room.top, room.bottom - card.height);
    final lit = target;
    final middle = Offset(x(size.width / 2 - card.width / 2), y(size.height / 2 - card.height / 2));
    if (lit == null) return middle;
    final beside = y(lit.center.dy - card.height / 2);
    final centered = x(lit.center.dx - card.width / 2);
    if (lit.bottom + _gap + card.height <= room.bottom) return Offset(centered, lit.bottom + _gap);
    if (lit.top - _gap - card.height >= room.top) {
      return Offset(centered, lit.top - _gap - card.height);
    }
    if (lit.right + _gap + card.width <= room.right) return Offset(lit.right + _gap, beside);
    if (lit.left - _gap - card.width >= room.left) {
      return Offset(lit.left - _gap - card.width, beside);
    }
    return middle;
  }

  @override
  bool shouldRelayout(_CardLayout old) => old.target != target || old.safe != safe;
}

class _TutorialCard extends StatelessWidget {
  const _TutorialCard({
    required this.step,
    required this.hasAccounts,
    required this.onSkip,
    required this.onBack,
    required this.onNext,
  });

  final TutorialStep step;
  final bool hasAccounts;
  final VoidCallback onSkip;
  final VoidCallback onBack;
  final VoidCallback onNext;

  (String, String) _texts(AppLocalizations l10n) => switch (step) {
    TutorialStep.welcome => (l10n.tutorialWelcomeTitle, l10n.tutorialWelcomeBody),
    TutorialStep.accounts => (l10n.tutorialAccountsTitle, l10n.tutorialAccountsBody),
    TutorialStep.transactions => (l10n.tutorialTransactionsTitle, l10n.tutorialTransactionsBody),
    TutorialStep.reports => (l10n.tutorialReportsTitle, l10n.tutorialReportsBody),
    TutorialStep.inbox => (l10n.tutorialInboxTitle, l10n.tutorialInboxBody),
    TutorialStep.otherOptions => (l10n.tutorialOptionsTitle, l10n.tutorialOptionsBody),
    TutorialStep.settings => (l10n.tutorialSettingsTitle, l10n.tutorialSettingsBody),
    TutorialStep.privacy => (l10n.tutorialPrivacyTitle, l10n.tutorialPrivacyBody),
    TutorialStep.start when hasAccounts => (l10n.tutorialNewTitle, l10n.tutorialNewBody),
    TutorialStep.start => (l10n.tutorialFirstAccountTitle, l10n.tutorialFirstAccountBody),
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final (title, body) = _texts(l10n);
    final first = step == TutorialStep.welcome;
    final last = step == TutorialStep.start;
    return Card(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Insets.lg, Insets.sm, Insets.lg, Insets.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: first
                      ? const SizedBox.shrink()
                      : Text(
                          l10n.tutorialProgress(step.index, TutorialStep.values.length - 1),
                          style: text.bodySmall,
                        ),
                ),
                TextButton(onPressed: onSkip, child: Text(l10n.tutorialSkip)),
              ],
            ),
            Semantics(
              liveRegion: true,
              container: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(title, style: text.titleMedium),
                  const SizedBox(height: Insets.sm),
                  Text(body, style: text.bodyMedium),
                ],
              ),
            ),
            const SizedBox(height: Insets.lg),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: Insets.sm,
              runSpacing: Insets.sm,
              children: [
                if (!first) TextButton(onPressed: onBack, child: Text(l10n.tutorialBack)),
                FilledButton(
                  key: const ValueKey('tutorial-next'),
                  autofocus: true,
                  onPressed: onNext,
                  child: Text(switch (step) {
                    TutorialStep.welcome => l10n.tutorialStart,
                    _ when !last => l10n.tutorialNext,
                    _ when hasAccounts => l10n.tutorialDone,
                    _ => l10n.tutorialCreateAccount,
                  }),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
