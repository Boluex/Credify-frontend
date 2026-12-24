import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'format.dart';
import 'theme.dart';

class Screen extends StatelessWidget {
  const Screen({
    super.key,
    required this.title,
    required this.child,
    this.bottom,
    this.actions,
    this.preview = false,
  });
  final String title;
  final Widget child;
  final Widget? bottom;
  final List<Widget>? actions;
  final bool preview;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(title),
      actions: actions,
      leadingWidth: 64,
      leading: Padding(
        padding: const EdgeInsets.only(left: 16),
        child: Center(
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: context.colors.surface,
              shape: BoxShape.circle,
              border: context.dark
                  ? Border.all(color: context.colors.outlineVariant)
                  : null,
              boxShadow: context.dark
                  ? const []
                  : const [
                      BoxShadow(
                        color: Color(0x0D0F181D),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: const Icon(Icons.arrow_back_rounded, size: 20),
              onPressed: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.pop(context);
                } else {
                  Navigator.of(context).pushReplacementNamed('/');
                }
              },
            ),
          ),
        ),
      ),
    ),
    body: SafeArea(
      top: false,
      child: Column(
        children: [
          if (preview) const PreviewNotice(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              child: child,
            ),
          ),
        ],
      ),
    ),
    bottomNavigationBar: bottom == null
        ? null
        : Container(
            margin: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              border: context.dark
                  ? Border(
                      top: BorderSide(color: context.colors.outlineVariant),
                    )
                  : null,
              boxShadow: context.dark
                  ? const []
                  : const [
                      BoxShadow(
                        color: Color(0x0F0F181D),
                        blurRadius: 16,
                        offset: Offset(0, -4),
                      ),
                    ],
            ),
            child: SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: bottom!,
            ),
          ),
  );
}

class PreviewNotice extends StatelessWidget {
  const PreviewNotice({super.key});
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      width: double.infinity,
      color: context.tint,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Text(
        'UI preview · Sample state, no verification performed',
        style: context.text.bodySmall?.copyWith(
          color: context.colors.primary,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
  );
}

class Heading extends StatelessWidget {
  const Heading(this.title, {super.key, this.subtitle});
  final String title;
  final String? subtitle;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: context.text.headlineSmall?.copyWith(
            fontSize: 26,
            height: 1.25,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 8),
          Text(
            subtitle!,
            style: context.text.bodyLarge?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ],
      ],
    ),
  );
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color,
    this.borderColor,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  @override
  Widget build(BuildContext context) {
    final useBorder = borderColor != null || context.dark;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? context.colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: useBorder
            ? Border.all(
                color: borderColor ?? context.colors.outlineVariant,
                width: borderColor != null ? 1.5 : 1,
              )
            : null,
        boxShadow: borderColor == null ? context.cardShadow : const [],
      ),
      child: child,
    );
  }
}

class ActionButton extends StatelessWidget {
  const ActionButton(
    this.label, {
    super.key,
    this.onPressed,
    this.outline = false,
    this.busy = false,
    this.icon,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool outline;
  final bool busy;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final spinnerColor = outline
        ? context.colors.primary
        : context.colors.onPrimary;
    final content = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (busy) ...[
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: spinnerColor,
            ),
          ),
          const SizedBox(width: 12),
        ],
        if (!busy && icon != null) ...[
          Icon(icon, size: 20),
          const SizedBox(width: 8),
        ],
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );
    return SizedBox(
      width: double.infinity,
      child: outline
          ? OutlinedButton(onPressed: busy ? null : onPressed, child: content)
          : FilledButton(onPressed: busy ? null : onPressed, child: content),
    );
  }
}

class Notice extends StatelessWidget {
  const Notice(
    this.message, {
    super.key,
    this.icon = Icons.lock_outline_rounded,
    this.error = false,
  });
  final String message;
  final IconData icon;
  final bool error;
  @override
  Widget build(BuildContext context) {
    final fg = error ? context.colors.onErrorContainer : context.colors.primary;
    final bg = error ? context.colors.errorContainer : context.tint;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: context.colors.surface.withValues(
                alpha: context.dark ? 0.25 : 0.72,
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: fg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                message,
                style: context.text.bodyMedium?.copyWith(color: fg),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip(
    this.label, {
    super.key,
    this.warning = false,
    this.error = false,
  });
  final String label;
  final bool warning;
  final bool error;
  @override
  Widget build(BuildContext context) {
    final fg = error
        ? context.colors.error
        : warning
        ? (context.dark ? const Color(0xFFFFD28A) : Brand.warning)
        : context.colors.primary;
    final bg = error
        ? context.colors.errorContainer
        : warning
        ? (context.dark ? const Color(0xFF443216) : const Color(0xFFFEF3DC))
        : context.tint;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: context.text.labelMedium?.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.label, {super.key, this.action, this.onAction});
  final String label;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 12),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: context.text.titleLarge?.copyWith(fontSize: 18),
          ),
        ),
        if (action != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: const Size(48, 40),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(action!),
                const SizedBox(width: 2),
                const Icon(Icons.chevron_right_rounded, size: 18),
              ],
            ),
          ),
      ],
    ),
  );
}

class MenuRow extends StatelessWidget {
  const MenuRow(
    this.title, {
    super.key,
    required this.icon,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.iconColor,
    this.iconBackground,
    this.titleColor,
  });
  final String title;
  final IconData icon;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? iconColor;
  final Color? iconBackground;
  final Color? titleColor;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
    horizontalTitleGap: 14,
    leading: Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: iconBackground ?? context.tint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 22, color: iconColor ?? context.colors.primary),
    ),
    title: Text(
      title,
      style: context.text.labelLarge?.copyWith(
        fontSize: 15,
        color: titleColor ?? context.colors.onSurface,
      ),
    ),
    subtitle: subtitle == null
        ? null
        : Text(subtitle!, style: context.text.bodyMedium),
    trailing:
        trailing ??
        (onTap == null
            ? null
            : Icon(
                Icons.chevron_right_rounded,
                color: context.colors.onSurfaceVariant,
              )),
    onTap: onTap,
  );
}

class LabeledField extends StatelessWidget {
  const LabeledField(
    this.label, {
    super.key,
    required this.controller,
    this.hint,
    this.validator,
    this.keyboardType,
    this.formatters,
    this.obscure = false,
    this.suffix,
    this.prefixIcon,
    this.prefixText,
    this.autofillHints,
    this.onChanged,
    this.textStyle,
  });
  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? formatters;
  final bool obscure;
  final Widget? suffix;
  final IconData? prefixIcon;
  final String? prefixText;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final TextStyle? textStyle;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.text.labelLarge),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: keyboardType,
          inputFormatters: formatters,
          obscureText: obscure,
          enableSuggestions: !obscure,
          autocorrect: false,
          autofillHints: autofillHints,
          onChanged: onChanged,
          style: textStyle ?? context.text.bodyLarge,
          decoration: InputDecoration(
            hintText: hint,
            suffixIcon: suffix,
            prefixIcon: prefixIcon != null
                ? Icon(
                    prefixIcon,
                    size: 20,
                    color: context.colors.onSurfaceVariant,
                  )
                : prefixText != null
                ? Padding(
                    padding: const EdgeInsets.only(left: 16, right: 6),
                    child: Text(
                      prefixText!.trim(),
                      style: (textStyle ?? context.text.bodyLarge)?.copyWith(
                        fontFamily: 'Inter',
                      ),
                    ),
                  )
                : null,
            prefixIconConstraints: prefixIcon == null && prefixText != null
                ? const BoxConstraints(minWidth: 0, minHeight: 0)
                : null,
          ),
          autovalidateMode: AutovalidateMode.onUserInteraction,
        ),
      ],
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.action,
  });
  final IconData icon;
  final String title;
  final String description;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 8),
    child: Column(
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            color: context.tint,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: context.colors.surface,
                shape: BoxShape.circle,
                boxShadow: context.cardShadow,
              ),
              child: Icon(icon, size: 30, color: context.colors.primary),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          title,
          style: context.text.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          description,
          textAlign: TextAlign.center,
          style: context.text.bodyLarge?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
        if (action != null) ...[const SizedBox(height: 24), action!],
      ],
    ),
  );
}

class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.width = 120, this.white = false});
  final double width;
  final bool white;
  @override
  Widget build(BuildContext context) => white
      ? Image.asset(
          'assets/brand/logo-dark.png',
          width: width,
          color: Colors.white,
          colorBlendMode: BlendMode.srcIn,
          semanticLabel: 'Credify',
          excludeFromSemantics: false,
        )
      : Image.asset(
          'assets/brand/logo-${context.dark ? 'dark' : 'light'}.png',
          width: width,
          semanticLabel: 'Credify',
          excludeFromSemantics: false,
        );
}

class QuickAction extends StatelessWidget {
  const QuickAction({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.emphasized = false,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool emphasized;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: emphasized ? Brand.deep : context.tint,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              icon,
              size: 24,
              color: emphasized ? Colors.white : context.colors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.text.labelLarge?.copyWith(fontSize: 14),
          ),
        ],
      ),
    ),
  );
}

class ServiceTile extends StatelessWidget {
  const ServiceTile({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: context.tint,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 22, color: context.colors.primary),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              softWrap: false,
              style: context.text.bodyMedium?.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: context.colors.onSurface,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class AvatarInitials extends StatelessWidget {
  const AvatarInitials({super.key, required this.name, this.size = 44});
  final String name;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: Brand.deep, shape: BoxShape.circle),
    alignment: Alignment.center,
    child: Text(
      initialsOf(name),
      style: TextStyle(
        fontFamily: 'Outfit',
        fontSize: size * 0.38,
        fontWeight: FontWeight.w700,
        color: Colors.white,
        height: 1,
      ),
    ),
  );
}

/// An explicit local integration boundary, with no timers or simulated results.
Future<void> unavailable(
  BuildContext context, {
  String title = 'Service not connected',
  String? detail,
}) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (sheetContext) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Heading(
            title,
            subtitle:
                detail ??
                'This interface is ready for integration. No request was sent and no account was changed.',
          ),
          ActionButton('Got it', onPressed: () => Navigator.pop(sheetContext)),
        ],
      ),
    ),
  ),
);
