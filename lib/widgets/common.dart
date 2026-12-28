import 'package:flutter/material.dart';

import '../native.dart';
import '../theme.dart';

class Palette {
  final Color fg;
  final Color bg;
  final IconData icon;
  const Palette(this.fg, this.bg, this.icon);
}

Palette paletteFor(Level l) => switch (l) {
      Level.high => const Palette(C.red, C.redSoft, Icons.gpp_bad_rounded),
      Level.suspicious => const Palette(Color(0xFF8A5A00), C.amberSoft, Icons.warning_amber_rounded),
      Level.safe => const Palette(C.green, C.greenSoft, Icons.verified_rounded),
    };

/// White rounded card with a visible border. The app's basic building block.
class Tile extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? border;
  final VoidCallback? onTap;
  const Tile({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color,
    this.border,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color ?? C.card,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: border ?? C.line, width: 1.6),
          ),
          child: child,
        ),
      ),
    );
  }
}

class PageTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  const PageTitle(this.title, {super.key, this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, height: 1.1)),
              if (subtitle != null) ...[
                const SizedBox(height: 8),
                Text(subtitle!,
                    style: const TextStyle(fontSize: 16, color: C.inkSoft, height: 1.4)),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class NumberedStep extends StatelessWidget {
  final int n;
  final String text;
  final Color color;
  const NumberedStep(this.n, this.text, {super.key, this.color = C.ink});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Text('$n',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(text, style: const TextStyle(fontSize: 16.5, height: 1.4)),
            ),
          ),
        ],
      ),
    );
  }
}

String timeAgo(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'now';
  if (d.inMinutes < 60) return '${d.inMinutes} min';
  if (d.inHours < 24) return '${d.inHours} h';
  return '${d.inDays} d';
}

IconData iconForType(String type) {
  if (type.contains('UPI')) return Icons.currency_rupee_rounded;
  if (type.contains('arrest')) return Icons.local_police_rounded;
  if (type.contains('OTP')) return Icons.password_rounded;
  if (type.contains('KYC')) return Icons.badge_rounded;
  if (type.contains('APK')) return Icons.android_rounded;
  if (type.contains('link')) return Icons.link_rounded;
  if (type.contains('Investment')) return Icons.trending_up_rounded;
  if (type.contains('Lottery')) return Icons.card_giftcard_rounded;
  if (type.contains('utility')) return Icons.bolt_rounded;
  return Icons.report_gmailerrorred_rounded;
}
