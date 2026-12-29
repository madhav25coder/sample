import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// The WarrantyWallet brand mark: a blue rounded tile with a protected shield
/// and a small receipt detail.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 72, this.showShadow = true});

  final double size;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final radius = size * 0.28;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF2F80E8), AppColors.primary],
        ),
        boxShadow: showShadow
            ? <BoxShadow>[
                BoxShadow(
                  color: AppColors.primaryDark.withValues(alpha: 0.28),
                  blurRadius: size * 0.35,
                  offset: Offset(0, size * 0.12),
                ),
              ]
            : null,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Icon(
            Icons.verified_user_rounded,
            color: Colors.white,
            size: size * 0.58,
          ),
          Positioned(
            right: size * 0.14,
            bottom: size * 0.13,
            child: Container(
              width: size * 0.32,
              height: size * 0.32,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: AppColors.primaryDark.withValues(alpha: 0.2),
                    blurRadius: size * 0.08,
                  ),
                ],
              ),
              child: Icon(
                Icons.receipt_long_rounded,
                color: AppColors.primary,
                size: size * 0.19,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Logo + wordmark used on auth screens and profile headers.
class BrandLockup extends StatelessWidget {
  const BrandLockup({
    super.key,
    this.light = false,
    this.logoSize = 64,
    this.titleSize = 26,
    this.showTagline = false,
    this.center = true,
  });

  final bool light;
  final double logoSize;
  final double titleSize;
  final bool showTagline;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final textColor = light ? Colors.white : AppColors.textDark;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          center ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: <Widget>[
        BrandLogo(size: logoSize),
        const SizedBox(height: 14),
        RichText(
          textAlign: center ? TextAlign.center : TextAlign.start,
          text: TextSpan(
            style: TextStyle(
              fontSize: titleSize,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              color: textColor,
            ),
            children: <InlineSpan>[
              const TextSpan(text: 'Warranty'),
              TextSpan(
                text: 'Wallet',
                style: TextStyle(
                  color: light ? const Color(0xFFBFDBFE) : AppColors.primary,
                ),
              ),
            ],
          ),
        ),
        if (showTagline) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            'Every warranty. One wallet.',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: light
                  ? Colors.white.withValues(alpha: 0.8)
                  : AppColors.textMuted,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ],
    );
    return content;
  }
}
