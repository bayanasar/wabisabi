import 'package:flutter/material.dart';

import '../materials/surface.dart';
import '../theme/typography.dart';
import '../theme/wab_theme.dart';
import '../tokens/material.dart';
import '../theme/type_scale.dart';
import 'press.dart';

/// A quiet notice/toast specimen using paper + ink rather than a filled modern
/// alert card.
class WabNotice extends StatelessWidget {
  const WabNotice({
    super.key,
    required this.title,
    this.message,
    this.dotColor,
    this.onDismiss,
    this.dismissLabel,
  });

  final String title;
  final String? message;
  final Color? dotColor;
  final VoidCallback? onDismiss;

  /// What a screen reader calls the mark that closes it. When null, what the
  /// app's Material localizations call a close button, and `Close` in an app
  /// that has none, such as a `CupertinoApp`: give it there in any other
  /// language.
  final String? dismissLabel;

  @override
  Widget build(BuildContext context) {
    final wab = WabTheme.of(context);
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: wab.lineColor, width: WAB_RULE_HAIRLINE),
      ),
      child: WabSurface(
        kind: WabSurfaceKind.paper,
        clip: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(top: 6, right: 8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: dotColor ?? wab.sealColor,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: wab.textColor,
                        fontFamily: WabFonts.of(context).kaiFamily,
                        fontFamilyFallback: WabFonts.of(context).kaiFallback,
                        fontSize: WabType.body,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (message != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        message!,
                        style: TextStyle(
                          color: wab.mutedColor,
                          fontFamily: WabFonts.of(context).kaiFamily,
                          fontFamilyFallback: WabFonts.of(context).kaiFallback,
                          fontSize: WabType.gloss,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (onDismiss != null)
                WabPress(
                  onPressed: onDismiss,
                  label: dismissLabel ??
                      Localizations.of<MaterialLocalizations>(
                        context,
                        MaterialLocalizations,
                      )?.closeButtonTooltip ??
                      'Close',
                  child: Icon(Icons.close, size: 12, color: wab.mutedColor),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
