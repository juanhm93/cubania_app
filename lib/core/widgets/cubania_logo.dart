import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The Cubanía logo in cream, over the app's black background.
class CubaniaLogo extends StatelessWidget {
  const CubaniaLogo({super.key, this.height = 160});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/logo_white.png',
      height: height,
      fit: BoxFit.contain,
      color: CubaniaColors.text,
      colorBlendMode: BlendMode.srcIn,
      semanticLabel: 'Cubanía',
    );
  }
}
