import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/widgets.dart';

/// The bear's two poses on the auth screens.
enum BearPose {
  /// Eyes open, looking down at the form (blinks now and then).
  watching,

  /// Paws over its eyes: a password is being typed and is hidden.
  covering,
}

/// Turns the form's state into the bear's pose and reactions:
///  * a password field focused → covering, unless that field's "show password" eye is on (peeking);
///  * any other field focused, or nothing focused → watching;
///  * text changing in a field → a slight head sway ([typing]);
///  * [success] → a happy bounce, [error] → a short shake.
/// The screen owns it (create in initState, dispose before its FocusNodes and controllers).
class AuthBearController extends ChangeNotifier {
  AuthBearController({
    List<FocusNode> passwordFields = const [],
    List<TextEditingController> typingFields = const [],
  })  : _passwords = List.of(passwordFields),
        _typing = List.of(typingFields) {
    for (final node in _passwords) {
      node.addListener(notifyListeners);
    }
    for (final field in _typing) {
      _lastText[field] = field.text;
      field.addListener(_onText);
    }
  }

  final List<FocusNode> _passwords;
  final List<TextEditingController> _typing;
  final Map<TextEditingController, String> _lastText = {};
  final Set<FocusNode> _revealed = {};
  Timer? _typingTimer;
  bool _isTyping = false;
  int _successes = 0;
  int _errors = 0;

  /// How long after the last key press the bear keeps swaying.
  static const Duration typingPause = Duration(milliseconds: 700);

  BearPose get pose {
    for (final node in _passwords) {
      if (node.hasFocus) return _revealed.contains(node) ? BearPose.watching : BearPose.covering;
    }
    return BearPose.watching;
  }

  bool get typing => _isTyping;
  int get successes => _successes;
  int get errors => _errors;

  /// The "show password" eye of [field] was switched on ([shown]) or off.
  void setRevealed(FocusNode field, bool shown) {
    final changed = shown ? _revealed.add(field) : _revealed.remove(field);
    if (changed) notifyListeners();
  }

  void success() {
    _successes++;
    notifyListeners();
  }

  void error() {
    _errors++;
    notifyListeners();
  }

  void _onText() {
    var changed = false;
    for (final field in _typing) {
      if (_lastText[field] != field.text) {
        _lastText[field] = field.text;
        changed = true;
      }
    }
    if (!changed) return;                       // only the cursor moved
    _typingTimer?.cancel();
    _typingTimer = Timer(typingPause, () {
      _isTyping = false;
      notifyListeners();
    });
    if (!_isTyping) {
      _isTyping = true;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    for (final node in _passwords) {
      node.removeListener(notifyListeners);
    }
    for (final field in _typing) {
      field.removeListener(_onText);
    }
    super.dispose();
  }
}

/// The fluffy bear of Log in, Sign up and Forgot password, drawn from three pictures:
/// looking (default, blinks every 2.5–5 s, sometimes twice), blinking, and covering its eyes.
/// It breathes (1.00 ↔ 1.015 over 3.5 s), sways ±1° while the learner types, dips and squashes
/// a little when it covers or uncovers its eyes, bounces on success and shakes on error.
/// With "remove animations" on, the pictures simply cross-fade (150 ms) and nothing else moves.
/// A missing picture falls back to the app mascot (BfImageMascot).
class AuthBear extends StatefulWidget {
  const AuthBear({super.key, required this.controller, required this.size});

  final AuthBearController controller;
  final double size;

  /// Tests switch this off: no blink timer and no breathing.
  static bool animate = true;

  static const String look = 'assets/mascot/bear_look.png';
  static const String blink = 'assets/mascot/bear_blink.png';
  static const String cover = 'assets/mascot/bear_cover.png';
  static const List<String> pictures = [look, blink, cover];

  static const Duration swap = Duration(milliseconds: 180);
  static const Duration plainSwap = Duration(milliseconds: 150);
  static const Duration blinkTime = Duration(milliseconds: 140);

  @override
  State<AuthBear> createState() => _AuthBearState();
}

class _AuthBearState extends State<AuthBear> with TickerProviderStateMixin {
  late final AnimationController _breath =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 3500));
  late final AnimationController _sway = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
  late final AnimationController _dip = AnimationController(vsync: this, duration: const Duration(milliseconds: 320));
  late final AnimationController _bounce = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
  late final AnimationController _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));

  final _random = math.Random();
  late BearPose _pose = widget.controller.pose;
  late int _successes = widget.controller.successes;
  late int _errors = widget.controller.errors;
  Timer? _blinkTimer;
  bool _eyesClosed = false;
  bool _blinkSwap = false;          // the last picture change was a blink: swap almost instantly
  bool _motion = true;
  bool _precached = false;

  bool get _lively => AuthBear.animate && _motion;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onController);
  }

  @override
  void didUpdateWidget(AuthBear oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onController);
      widget.controller.addListener(_onController);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motion = BfMotion.of(context);
    if (!_precached) {
      _precached = true;
      // All three pictures are decoded up front, so a swap never flickers.
      for (final path in AuthBear.pictures) {
        if (BfAssets.has(path) != false) {
          unawaited(precacheImage(AssetImage(path), context, onError: (error, stack) {}));
        }
      }
    }
    _syncLoops();
  }

  void _onController() {
    if (!mounted) return;
    final c = widget.controller;
    setState(() {
      if (c.pose != _pose) {
        _pose = c.pose;
        _blinkSwap = false;
        if (_pose == BearPose.covering) {
          _blinkTimer?.cancel();
          _blinkTimer = null;
          _eyesClosed = false;
        }
        if (_motion) _dip.forward(from: 0);
      }
      if (c.successes > _successes && _motion) _bounce.forward(from: 0);
      if (c.errors > _errors && _motion) _shake.forward(from: 0);
      _successes = c.successes;
      _errors = c.errors;
    });
    _syncLoops();
  }

  /// Starts or stops the breathing, the sway and the blink timer for the current state.
  void _syncLoops() {
    if (_lively) {
      if (!_breath.isAnimating) _breath.repeat();
    } else {
      _breath
        ..stop()
        ..value = 0;
    }
    if (_lively && widget.controller.typing) {
      if (!_sway.isAnimating) _sway.repeat();
    } else if (_sway.isAnimating || _sway.value != 0) {
      _sway
        ..stop()
        ..value = 0;
    }
    if (_lively && _pose == BearPose.watching) {
      _blinkTimer ??= _nextBlink();
    } else {
      _blinkTimer?.cancel();
      _blinkTimer = null;
    }
  }

  Timer _nextBlink() => Timer(Duration(milliseconds: 2500 + _random.nextInt(2500)), () => _closeEyes(twice: _random.nextDouble() < 0.25));

  void _closeEyes({required bool twice}) {
    if (!mounted || _pose != BearPose.watching) return;
    setState(() {
      _eyesClosed = true;
      _blinkSwap = true;
    });
    _blinkTimer = Timer(AuthBear.blinkTime, () {
      if (!mounted) return;
      setState(() => _eyesClosed = false);
      _blinkTimer = twice
          ? Timer(const Duration(milliseconds: 170), () => _closeEyes(twice: false))
          : _nextBlink();
    });
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onController);
    _blinkTimer?.cancel();
    _breath.dispose();
    _sway.dispose();
    _dip.dispose();
    _bounce.dispose();
    _shake.dispose();
    super.dispose();
  }

  String get _picture =>
      _pose == BearPose.covering ? AuthBear.cover : (_eyesClosed ? AuthBear.blink : AuthBear.look);

  Widget _fallback() => Center(
        child: BfImageMascot(
          mood: _pose == BearPose.covering ? MascotMood.coverEyes : MascotMood.idle,
          size: widget.size * 0.7,
        ),
      );

  Widget _image(String path) {
    if (BfAssets.has(path) == false) return _fallback();
    return Image.asset(
      path,
      width: widget.size,
      height: widget.size,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      errorBuilder: (context, error, stack) => _fallback(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final path = _picture;
    final duration = _blinkSwap ? const Duration(milliseconds: 40) : (_motion ? AuthBear.swap : AuthBear.plainSwap);
    final pictures = AnimatedSwitcher(
      duration: duration,
      layoutBuilder: (current, previous) => Stack(alignment: Alignment.center, children: [...previous, ?current]),
      child: KeyedSubtree(key: ValueKey(path), child: _image(path)),
    );

    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: widget.size,
          child: AnimatedBuilder(
            animation: Listenable.merge([_breath, _sway, _dip, _bounce, _shake]),
            child: pictures,
            builder: (context, child) {
              final dip = math.sin(math.pi * _dip.value);                    // 0 → 1 → 0
              final breath = 0.015 * (1 - math.cos(2 * math.pi * _breath.value)) / 2;
              final bounce = Curves.easeOut.transform(math.sin(math.pi * _bounce.value).clamp(0.0, 1.0));
              final shake = 6 * math.sin(2 * math.pi * 3 * _shake.value) * (1 - _shake.value * 0.4);
              final sway = (math.pi / 180) * math.sin(2 * math.pi * _sway.value);   // ±1°
              return Transform.translate(
                offset: Offset(_shake.isAnimating ? shake : 0, 6 * dip - 10 * bounce),
                child: Transform.rotate(
                  angle: sway,
                  alignment: Alignment.bottomCenter,
                  child: Transform.scale(
                    scale: (1 + breath) * (1 - 0.03 * dip),
                    alignment: Alignment.bottomCenter,
                    child: child,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
