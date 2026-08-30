import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// "Fork me at GitHub" ribbon pinned to the bottom-left corner, slanting
/// diagonally ("\" shape) so its two ends touch the left edge and the
/// bottom edge of the screen. Small enough to not obscure main content.
///
/// Links to the Ventures / inome repo.
class GitHubRibbon extends StatelessWidget {
  const GitHubRibbon({super.key});

  static const Color _ribbonColor = Color(0xFF6C68FF);
  static const String _repoUrl = 'https://github.com/sfowooza/personal_ventures';

  // Ribbon dimensions — just big enough for the icon + text
  static const double _ribbonW = 220.0;
  static const double _ribbonH = 34.0;

  @override
  Widget build(BuildContext context) {
    // After +45° rotation around center, the bounding box is D×D
    final d = (_ribbonW + _ribbonH) / math.sqrt2;
    // Position so the leftmost rotated corner touches x=0 (left edge)
    // and the bottommost rotated corner touches y=screenH (bottom edge).
    // The extra -10 / -12 accounts for anti-aliasing padding at the
    // rotated corners so the ribbon visually touches the edges.
    final left = d / 2 - _ribbonW / 2 - 10;
    final bottom = d / 2 - _ribbonH / 2 - 12;

    return Positioned(
      left: left,
      bottom: bottom,
      child: GestureDetector(
        onTap: () async {
          final uri = Uri.parse(_repoUrl);
          if (await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          }
        },
        child: Transform.rotate(
            angle: math.pi / 4, // +45° CW → "\" diagonal
            alignment: Alignment.center,
            child: Container(
              width: _ribbonW,
              height: _ribbonH,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF7C4DFF),
                    _ribbonColor,
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.code,
                    color: Colors.white,
                    size: 14,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Fork me at GitHub',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ),
    );
  }
}
