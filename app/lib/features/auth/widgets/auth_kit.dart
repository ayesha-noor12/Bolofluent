import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import 'auth_bear.dart';

/// Colours of the auth screens (everything else comes from AppColors).
class AuthColors {
  AuthColors._();

  static const Color title = Color(0xFF3B2E5A);
  static const Color placeholder = Color(0xFFA39BBF);
  static const Color line = Color(0xFFD9CFF0);
}

/// The frame of every auth screen: the shared gradient background, a round outlined back
/// button, the big left-aligned [title] with the [mascot], the [form] centred in the lower
/// half (max 320 wide) and an optional [footer] at the bottom.
/// It scrolls when space runs out (small phone, large text, keyboard) and never overflows.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.form,
    this.mascot,
    this.footer,
    this.showBack = true,
    this.formBelowTitle = false,
  });

  final Widget title;
  final Widget form;
  final Widget? mascot;
  final Widget? footer;
  final bool showBack;
  /// Verify email: the form sits a fixed 32 px under the title instead of floating centred
  /// in the middle of the screen.
  final bool formBelowTitle;

  static const double formMaxWidth = 320;
  static const double formGap = 32;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final mascotSize = math.min(140.0, media.size.width * 0.36);
    final canPop = Navigator.of(context).canPop();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      // Transparent, so the page route's shared gradient background shows through.
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: CustomScrollView(slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                    AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.screen + media.padding.bottom),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  SizedBox(
                    height: AuthBackButton.size,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: showBack && canPop ? const AuthBackButton() : null,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  Stack(clipBehavior: Clip.none, children: [
                    if (mascot != null)
                      Positioned(
                        right: -AppSpacing.xs,
                        top: -mascotSize * 0.62,
                        child: SizedBox.square(dimension: mascotSize, child: Center(child: mascot)),
                      ),
                    Padding(
                      padding: EdgeInsets.only(right: mascot == null ? 0 : mascotSize * 0.35),
                      child: title,
                    ),
                  ]),
                  if (formBelowTitle) ...[
                    const SizedBox(height: formGap),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: formMaxWidth),
                        child: form,
                      ),
                    ),
                    const Spacer(),
                  ] else ...[
                    const SizedBox(height: AppSpacing.xl),
                    const Spacer(),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: formMaxWidth),
                        child: form,
                      ),
                    ),
                    const Spacer(),
                  ],
                  if (footer != null) ...[
                    const SizedBox(height: AppSpacing.xl),
                    BfEntrance(index: 8, child: footer!),
                  ],
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Log in, Sign up and Forgot password: the big bear at the top centre, its chest hidden behind
/// the top of a white form card (radius 28, soft purple shadow, 24 px padding) with a small
/// [title]. While the keyboard is open the bear shrinks to 60 % of the width (250 ms), which
/// lifts the card; everything scrolls, so nothing overflows on small phones.
class AuthBearScaffold extends StatelessWidget {
  const AuthBearScaffold({
    super.key,
    required this.bear,
    required this.title,
    required this.form,
    this.subtitle,
    this.footer,
    this.sizeScale = 1.0,
    this.padding,
    this.titleOverlay = false,
  });

  final AuthBearController bear;
  final String title;
  final String? subtitle;
  final Widget form;
  final Widget? footer;
  /// Shrinks the bear (and the room it needs above the card) to this fraction of normal.
  /// Sign up uses ~0.72 so the card can start higher and everything fits above the fold.
  final double sizeScale;
  /// Overrides the card's padding on every side (default [cardPadding]).
  final EdgeInsetsGeometry? padding;
  /// Sign up only: the back button, title and subtitle float over the top of the bear instead
  /// of their own row above it (and instead of living inside the card), which frees up exactly
  /// the space they would otherwise need.
  final bool titleOverlay;

  static const double bearShare = 0.9;          // of the screen width
  static const double bearShareKeyboard = 0.6;
  /// The part of the bear's picture (its chest) behind the card.
  static const double chestHidden = 0.2;
  static const double cardRadius = 28;
  static const double cardPadding = 24;
  static const double cardMaxWidth = 440;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom > 0;
    final canPop = Navigator.of(context).canPop();

    final header = Semantics(
      header: true,
      child: Text(title, style: AppText.h2.copyWith(fontSize: 22, fontWeight: FontWeight.w700, color: AuthColors.title)),
    );
    final subtitleText =
        subtitle == null ? null : Text(subtitle!, style: AppText.bodySm.copyWith(fontSize: 14));
    final backButton = SizedBox(
      height: AuthBackButton.size,
      child: Align(alignment: Alignment.centerLeft, child: canPop ? const AuthBackButton() : null),
    );

    final card = BfGlassCard(
      strong: true,
      radius: cardRadius,
      padding: padding ?? const EdgeInsets.all(cardPadding),
      shadow: const [BoxShadow(color: Color(0x1F7C5CFC), blurRadius: 30, offset: Offset(0, 12))],
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        if (!titleOverlay) ...[
          header,
          if (subtitleText != null) ...[const SizedBox(height: AppSpacing.xs), subtitleText],
          const SizedBox(height: AppSpacing.lg),
        ],
        form,
      ]),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      // Transparent, so the page route's shared gradient background shows through.
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: LayoutBuilder(builder: (context, box) {
            final target = box.maxWidth * (keyboard ? bearShareKeyboard : bearShare) * sizeScale;
            return CustomScrollView(slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                      AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.screen + media.padding.bottom),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    if (!titleOverlay) backButton,
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: cardMaxWidth),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(end: target),
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeInOutCubic,
                          builder: (context, size, _) => Stack(clipBehavior: Clip.none, children: [
                            // The bear is wider than the content column: let it overhang both sides.
                            Positioned(
                              top: 0,
                              left: -box.maxWidth,
                              right: -box.maxWidth,
                              child: Center(child: AuthBear(controller: bear, size: size)),
                            ),
                            Padding(padding: EdgeInsets.only(top: size * (1 - chestHidden)), child: card),
                            // Sign up: the header floats over the bear's top instead of pushing it down.
                            if (titleOverlay)
                              Positioned(
                                top: 0,
                                left: 0,
                                right: 0,
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  backButton,
                                  const SizedBox(height: AppSpacing.xs),
                                  header,
                                  if (subtitleText != null) ...[const SizedBox(height: AppSpacing.xxs), subtitleText],
                                ]),
                              ),
                          ]),
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (footer != null) ...[
                      const SizedBox(height: AppSpacing.lg),
                      BfEntrance(index: 8, child: footer!),
                    ],
                  ]),
                ),
              ),
            ]);
          }),
        ),
      ),
    );
  }
}

/// Fade + 24 px rise for form items, 60 ms apart.
List<Widget> authStagger(List<Widget> items, {int start = 1}) => [
      for (final (i, item) in items.indexed)
        item is SizedBox
            ? item
            : BfEntrance(
                index: start + i,
                offset: 24,
                stagger: const Duration(milliseconds: 60),
                child: item,
              ),
    ];

/// Round, transparent back button with a thin outline and a thin chevron.
class AuthBackButton extends StatelessWidget {
  const AuthBackButton({super.key});

  static const double size = 44;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Back',
      child: Semantics(
        button: true,
        label: 'Back',
        excludeSemantics: true,
        child: BfPressable(
          onTap: () => Navigator.of(context).maybePop(),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AuthColors.title.withValues(alpha: 0.25)),
            ),
            child: const Icon(Icons.chevron_left_rounded, size: 26, color: AuthColors.title),
          ),
        ),
      ),
    );
  }
}

/// Shared sizes of every auth field and button: same width (the card's), 56 px tall, radius 16,
/// 16 px apart.
class AuthSizes {
  AuthSizes._();

  static const double height = 56;
  static const double radius = 16;
  static const double gap = 16;
  static const double labelGap = 6;
}

/// A labelled input: the label above, then a white 56 px box (radius 16, #E2D9FF border) with a
/// leading [icon]. Focused = a purple border; error = a rose border, a 12 px message under it and
/// one shake. Password fields get their own show/hide eye. Works inside a [Form].
class AuthPillField extends StatefulWidget {
  const AuthPillField({
    super.key,
    required this.label,
    this.icon,
    this.hint,
    this.controller,
    this.focusNode,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
    this.onChanged,
    this.isPassword = false,
    this.autofillHints,
    this.textCapitalization = TextCapitalization.none,
    this.onRevealChanged,
    this.enabled = true,
    this.boxHeight,
  });

  /// Password fields: called with true when the eye shows the password, false when it hides it.
  final ValueChanged<bool>? onRevealChanged;

  final String label;
  final IconData? icon;
  final String? hint;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final bool isPassword;
  final Iterable<String>? autofillHints;
  final TextCapitalization textCapitalization;
  final bool enabled;
  /// Overrides the box's minimum height (default [AuthSizes.height], 56).
  final double? boxHeight;

  static const double height = AuthSizes.height;

  @override
  State<AuthPillField> createState() => _AuthPillFieldState();
}

class _AuthPillFieldState extends State<AuthPillField> with SingleTickerProviderStateMixin {
  late final TextEditingController _controller = widget.controller ?? TextEditingController();
  late final FocusNode _focus = widget.focusNode ?? FocusNode();
  late final AnimationController _shake = AnimationController(vsync: this, duration: AppMotion.slow);
  bool _hidden = true;
  String? _shownError;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_rebuild);
  }

  @override
  void dispose() {
    _focus.removeListener(_rebuild);
    if (widget.controller == null) _controller.dispose();
    if (widget.focusNode == null) _focus.dispose();
    _shake.dispose();
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  void _onError(String? error) {
    if (error != null && error != _shownError && BfMotion.of(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _shake.forward(from: 0);
      });
    }
    _shownError = error;
  }

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      validator: (_) => widget.validator?.call(_controller.text),
      builder: (state) {
        _onError(state.errorText);
        final error = state.errorText;
        final focused = _focus.hasFocus;
        final border = error != null ? AppColors.error : (focused ? AppColors.primary : AppColors.outline);
        final iconColor = error != null ? AppColors.error : (focused ? AppColors.primary : AuthColors.placeholder);
        final box = AnimatedContainer(
          duration: AppMotion.fast,
          curve: AppMotion.standard,
          constraints: BoxConstraints(minHeight: widget.boxHeight ?? AuthSizes.height),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.glassField,
            borderRadius: BorderRadius.circular(AuthSizes.radius),
            border: Border.all(color: border, width: focused || error != null ? 1.5 : 1),
          ),
          child: TextField(
            controller: _controller,
            focusNode: _focus,
            enabled: widget.enabled,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            onSubmitted: widget.onSubmitted,
            onChanged: (value) {
              // Tells the Form; after the first submit the Form re-checks every field live.
              state.didChange(value);
              if (state.hasError) state.validate();         // clear the message once it is fixed
              widget.onChanged?.call(value);
            },
            onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),   // closes the keyboard
            obscureText: widget.isPassword && _hidden,
            enableSuggestions: !widget.isPassword,
            autocorrect: !widget.isPassword,
            autofillHints: widget.autofillHints,
            textCapitalization: widget.textCapitalization,
            cursorColor: AppColors.primary,
            style: AppText.bodyLg.copyWith(fontSize: 16, color: AppColors.ink),
            // Keep the field AND the button under it above the keyboard.
            scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 160),
            decoration: InputDecoration(
              hintText: widget.hint,
              hintStyle: AppText.bodySm.copyWith(fontSize: 15, color: AuthColors.placeholder),
              filled: false,
              isDense: true,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              contentPadding: EdgeInsets.fromLTRB(widget.icon == null ? 16 : 0, 8, widget.isPassword ? 0 : 16, 8),
              prefixIcon: widget.icon == null ? null : Icon(widget.icon, size: 20, color: iconColor),
              prefixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 40),
              suffixIcon: widget.isPassword
                  ? IconButton(
                      tooltip: _hidden ? 'Show password' : 'Hide password',
                      color: AuthColors.placeholder,
                      icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                      onPressed: () {
                        setState(() => _hidden = !_hidden);
                        widget.onRevealChanged?.call(!_hidden);
                      },
                    )
                  : null,
            ),
          ),
        );
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: AuthSizes.labelGap),
            child: Text(widget.label, style: AppText.labelSm.copyWith(fontSize: 14, color: AuthColors.title)),
          ),
          AnimatedBuilder(
            animation: _shake,
            child: box,
            builder: (context, child) {
              final t = _shake.value;
              return Transform.translate(offset: Offset(math.sin(t * math.pi * 4) * 8 * (1 - t), 0), child: child);
            },
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
              child: Text(error, style: AppText.caption.copyWith(fontSize: 12, color: AppColors.error)),
            ),
        ]);
      },
    );
  }
}

/// The main action: a full-width purple button, 56 px tall, radius 16; three fading dots while
/// [loading]. Disabled (faded, not tappable) when [onPressed] is null; not tappable while [loading].
class AuthPillButton extends StatelessWidget {
  const AuthPillButton({super.key, required this.label, required this.onPressed, this.loading = false, this.index = 5});

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final int index;

  static const double height = AuthSizes.height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return BfEntrance(
      index: index,
      offset: 0,
      scaleFrom: 0.9,
      curve: Curves.easeOutBack,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: label,
        excludeSemantics: true,
        child: BfPressable(
          onTap: enabled ? onPressed : null,
          child: AnimatedOpacity(
            duration: AppMotion.fast,
            opacity: onPressed == null ? 0.5 : 1,
            child: Container(
              constraints: const BoxConstraints(minHeight: height),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AuthSizes.radius),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.primaryLight, AppColors.primaryPressed],
                ),
                boxShadow: onPressed == null
                    ? null
                    : const [BoxShadow(color: Color(0x407C5CFC), blurRadius: 20, offset: Offset(0, 8))],
              ),
              child: loading
                  ? const _Dots()
                  : Text(label,
                      textAlign: TextAlign.center,
                      style: AppText.button.copyWith(fontSize: 16, color: AppColors.onPrimary)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Three dots fading in turn (still with "remove animations" on).
class _Dots extends StatefulWidget {
  const _Dots({this.color = AppColors.onPrimary});

  final Color color;

  @override
  State<_Dots> createState() => _DotsState();
}

class _DotsState extends State<_Dots> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (BfMotion.of(context)) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 22,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < 3; i++)
            Container(
              width: 7,
              height: 7,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color.withValues(
                  alpha: _c.isAnimating ? 0.35 + 0.65 * (0.5 + 0.5 * math.sin(2 * math.pi * (_c.value - i / 3))) : 0.9,
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

/// "—— or ——": two thin lines across the card with "or" between them.
class AuthOrDivider extends StatelessWidget {
  const AuthOrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    Widget line() => Expanded(child: Container(height: 1, color: AuthColors.line));
    return Row(children: [
      line(),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        child: Text('or', style: AppText.caption.copyWith(color: AuthColors.placeholder)),
      ),
      line(),
    ]);
  }
}

/// "Continue with Google": a full-width white bar, the same size as the fields (56 px, radius 16,
/// #E2D9FF border), with the Google "G" and the label centred together.
/// Purple dots while [loading]; [onPressed] null = disabled.
class AuthGoogleButton extends StatelessWidget {
  const AuthGoogleButton({super.key, required this.onPressed, this.loading = false});

  final VoidCallback? onPressed;
  final bool loading;

  static const String label = 'Continue with Google';
  static const String logo = 'assets/brand/google_g.png';

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: BfPressable(
        onTap: enabled ? onPressed : null,
        child: Container(
          constraints: const BoxConstraints(minHeight: AuthSizes.height),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AuthSizes.radius),
            border: Border.all(color: AppColors.outline),
          ),
          child: loading
              ? const _Dots(color: AppColors.primary)
              // One line always: on a very narrow screen the label shrinks instead of wrapping.
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    BfIllustration.file(
                      logo,
                      size: 20,
                      fallback: const SizedBox.square(dimension: 20, child: CustomPaint(painter: GoogleGPainter())),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(label,
                        maxLines: 1,
                        style: AppText.button.copyWith(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink)),
                  ]),
                ),
        ),
      ),
    );
  }
}

/// The four-colour Google "G", drawn in code (used while assets/brand/google_g.png is missing).
class GoogleGPainter extends CustomPainter {
  const GoogleGPainter();

  static const Color blue = Color(0xFF4285F4);
  static const Color green = Color(0xFF34A853);
  static const Color yellow = Color(0xFFFBBC05);
  static const Color red = Color(0xFFEA4335);

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final stroke = side * 0.2;
    final centre = size.center(Offset.zero);
    final ring = Rect.fromCircle(center: centre, radius: (side - stroke) / 2);
    double deg(double d) => d * math.pi / 180;
    Paint pen(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    // Angles start at 3 o'clock and go clockwise; the opening is at the top right.
    canvas.drawArc(ring, deg(0), deg(45), false, pen(blue));
    canvas.drawArc(ring, deg(45), deg(90), false, pen(green));
    canvas.drawArc(ring, deg(135), deg(80), false, pen(yellow));
    canvas.drawArc(ring, deg(215), deg(100), false, pen(red));
    // The blue bar from the centre to the right edge.
    canvas.drawRect(
      Rect.fromLTRB(centre.dx, centre.dy - stroke / 2, ring.right + stroke / 2, centre.dy + stroke / 2),
      Paint()..color = blue,
    );
  }

  @override
  bool shouldRepaint(GoogleGPainter oldDelegate) => false;
}

/// "Already have an account? Log in": the link part is purple and tappable.
class AuthFooterLink extends StatelessWidget {
  const AuthFooterLink({super.key, required this.prompt, required this.link, required this.onTap});

  final String prompt;
  final String link;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('$prompt ', style: AppText.bodySm.copyWith(fontSize: 14)),
        AuthTextLink(label: link, onTap: onTap),
      ],
    );
  }
}

/// A purple text link with a 44 px tall tap area.
class AuthTextLink extends StatelessWidget {
  const AuthTextLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Text(label,
              style: AppText.bodySm.copyWith(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.primary)),
        ),
      ),
    );
  }
}
