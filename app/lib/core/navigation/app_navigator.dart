import 'package:flutter/widgets.dart';

/// The app's root navigator (given to MaterialApp).
/// AuthGate uses it to close pushed screens (Login, Verify code …) when the learner
/// logs in or out, without needing a BuildContext.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();
