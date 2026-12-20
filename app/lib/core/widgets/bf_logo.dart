import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';
import 'bf_assets.dart';

/// The Bolo Fluent wordmark, tinted brand purple so it reads clearly on the light gradient.
/// Falls back to purple text ("Bolo Fluent") only when the picture is missing.
///
/// With no explicit [height], it scales with the screen width: [AppSizes.headerLogoHeight]
/// from [AppSizes.headerLogoFullAt] px wide, shrinking down to [AppSizes.headerLogoMinHeight]
/// at [AppSizes.headerLogoShrinkAt] px so it never overflows a narrow header.
class BfLogo extends StatelessWidget {
  const BfLogo({super.key, this.height});

  final double? height;

  static const String _path = 'assets/brand/logo_wordmark.png';

  double _resolvedHeight(BuildContext context) {
    if (height != null) return height!;
    final width = MediaQuery.sizeOf(context).width;
    const minW = AppSizes.headerLogoShrinkAt;
    const maxW = AppSizes.headerLogoFullAt;
    const minH = AppSizes.headerLogoMinHeight;
    const maxH = AppSizes.headerLogoHeight;
    if (width <= minW) return minH;
    if (width >= maxW) return maxH;
    final t = (width - minW) / (maxW - minW);
    return minH + (maxH - minH) * t;
  }

  @override
  Widget build(BuildContext context) {
    final h = _resolvedHeight(context);
    final fallback = Align(
      alignment: Alignment.centerLeft,
      child: Text('Bolo Fluent', style: AppText.h3.copyWith(color: AppColors.primary)),
    );
    final has = BfAssets.has(_path);
    final child = has == false
        ? fallback
        : ColorFiltered(
            // Single- or multi-colour source, either way: a solid brand-purple silhouette.
            colorFilter: const ColorFilter.mode(AppColors.primary, BlendMode.srcIn),
            child: Image.asset(
              _path,
              height: h,
              fit: BoxFit.contain,
              alignment: Alignment.centerLeft,
              frameBuilder: (context, child, frame, sync) => (frame == null && !sync) ? fallback : child,
              errorBuilder: (context, error, stack) => fallback,
            ),
          );
    return SizedBox(height: h, child: child);
  }
}
