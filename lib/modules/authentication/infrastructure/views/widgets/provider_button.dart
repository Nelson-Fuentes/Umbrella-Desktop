import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../domain/entities/identity_provider.dart';
import '../../../domain/enums/provider_status.dart';

class ProviderButton extends StatefulWidget {
  const ProviderButton({super.key, required this.provider, this.onPressed});

  final IdentityProvider provider;
  final VoidCallback? onPressed;

  @override
  State<ProviderButton> createState() => _ProviderButtonState();
}

class _ProviderButtonState extends State<ProviderButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;
    final comingSoon = provider.status == ProviderStatus.comingSoon;
    const padding = EdgeInsets.symmetric(horizontal: 16, vertical: 12);
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(10)),
    );
    final label = Text(
      provider.id == 'password'
          ? 'Continuar con correo y contraseña'
          : 'Continuar con ${provider.displayName}',
      textAlign: TextAlign.center,
    );
    const chrome = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size.zero),
      visualDensity: VisualDensity.standard,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: WidgetStatePropertyAll(shape),
      textStyle: WidgetStatePropertyAll(BrandTypography.providerButton),
      elevation: WidgetStatePropertyAll(0),
      shadowColor: WidgetStatePropertyAll(Colors.transparent),
      surfaceTintColor: WidgetStatePropertyAll(Colors.transparent),
      splashFactory: NoSplash.splashFactory,
    );
    if (comingSoon) {
      return OutlinedButton(
        onPressed: null,
        style: chrome.merge(
          OutlinedButton.styleFrom(
            disabledBackgroundColor: BrandColors.cream,
            disabledForegroundColor: BrandColors.disabledText,
            side: const BorderSide(color: BrandColors.border),
            padding: padding.add(const EdgeInsets.all(1)),
            disabledMouseCursor: SystemMouseCursors.forbidden,
            overlayColor: Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                color: BrandColors.border,
                shape: BoxShape.circle,
              ),
              child: SizedBox.square(dimension: 18),
            ),
            const SizedBox(width: 10),
            Flexible(child: label),
          ],
        ),
      );
    }
    return Listener(
      onPointerDown: (event) {
        if (widget.onPressed != null && event.buttons == kPrimaryButton) {
          setState(() => _pressed = true);
        }
      },
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: Transform.scale(
        scale: _pressed ? 0.99 : 1,
        child: FilledButton(
          onPressed: widget.onPressed,
          style: chrome.copyWith(
            backgroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.disabled)) {
                return BrandColors.mutedText;
              }
              return states.contains(WidgetState.hovered)
                  ? BrandColors.primary
                  : BrandColors.text;
            }),
            foregroundColor: const WidgetStatePropertyAll(Colors.white),
            padding: const WidgetStatePropertyAll(padding),
            animationDuration: const Duration(milliseconds: 150),
            overlayColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.focused) &&
                      !states.contains(WidgetState.hovered) &&
                      !states.contains(WidgetState.pressed)
                  ? Colors.white12
                  : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (provider.id == 'github') ...[
                SvgPicture.string(
                  _githubMark,
                  width: 20,
                  height: 20,
                  colorFilter: const ColorFilter.mode(
                    Colors.white,
                    BlendMode.srcIn,
                  ),
                  excludeFromSemantics: true,
                ),
                const SizedBox(width: 10),
              ],
              Flexible(child: label),
            ],
          ),
        ),
      ),
    );
  }
}

// GitHub mark from Primer Octicons. See assets/licenses/primer-octicons.txt.
const _githubMark = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16">
  <path d="M8 0C3.58 0 0 3.58 0 8c0 3.54 2.29 6.53 5.47 7.59.4.07.55-.17.55-.38 0-.19-.01-.82-.01-1.49-2.01.37-2.53-.49-2.69-.94-.09-.23-.48-.94-.82-1.13-.28-.15-.68-.52-.01-.53.63-.01 1.08.58 1.23.82.72 1.21 1.87.87 2.33.66.07-.52.28-.87.51-1.07-1.78-.2-3.64-.89-3.64-3.95 0-.87.31-1.59.82-2.15-.08-.2-.36-1.02.08-2.12 0 0 .67-.21 2.2.82.64-.18 1.32-.27 2-.27.68 0 1.36.09 2 .27 1.53-1.04 2.2-.82 2.2-.82.44 1.1.16 1.92.08 2.12.51.56.82 1.27.82 2.15 0 3.07-1.87 3.75-3.65 3.95.29.25.54.73.54 1.48 0 1.07-.01 1.93-.01 2.2 0 .21.15.46.55.38A8.01 8.01 0 0 0 16 8c0-4.42-3.58-8-8-8Z"/>
</svg>''';
