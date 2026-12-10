import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
      leading: BackButton(
        onPressed: () {
          if (Navigator.of(context).canPop()) {
            Navigator.pop(context);
          } else {
            Navigator.of(context).pushReplacementNamed('/');
          }
        },
      ),
    ),
    body: SafeArea(
      top: false,
      child: Column(
        children: [
          if (preview) const PreviewNotice(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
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
              color: context.theme.scaffoldBackgroundColor,
              border: Border(
                top: BorderSide(color: context.colors.outlineVariant),
              ),
            ),
            child: SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(24, 16, 24, 16),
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
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Text(
        'UI preview · Sample state, no verification performed',
        style: context.text.bodySmall?.copyWith(color: context.colors.primary),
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
        Text(title, style: context.text.headlineSmall),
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
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: color ?? context.colors.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: borderColor ?? context.colors.outlineVariant),
    ),
    child: child,
  );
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
    final content = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (busy) ...[
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: context.colors.primary,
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
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: error ? context.colors.errorContainer : context.tint,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 20,
          color: error
              ? context.colors.onErrorContainer
              : context.colors.primary,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            message,
            style: context.text.bodyMedium?.copyWith(
              color: error
                  ? context.colors.onErrorContainer
                  : context.colors.primary,
            ),
          ),
        ),
      ],
    ),
  );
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label, style: context.text.labelMedium?.copyWith(color: fg)),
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
        Expanded(child: Text(label, style: context.text.titleMedium)),
        if (action != null)
          TextButton(onPressed: onAction, child: Text(action!)),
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
  });
  final String title;
  final IconData icon;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
    minLeadingWidth: 24,
    leading: Icon(icon, color: context.colors.primary),
    title: Text(title, style: context.text.bodyLarge),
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
    this.autofillHints,
    this.onChanged,
  });
  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? formatters;
  final bool obscure;
  final Widget? suffix;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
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
          style: context.text.bodyLarge,
          decoration: InputDecoration(hintText: hint, suffixIcon: suffix),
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
    padding: const EdgeInsets.symmetric(vertical: 40),
    child: Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: context.tint,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 32, color: context.colors.primary),
        ),
        const SizedBox(height: 24),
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
  const BrandLogo({super.key, this.width = 120});
  final double width;
  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/brand/logo-${context.dark ? 'dark' : 'light'}.png',
    width: width,
    semanticLabel: 'Credify',
    excludeFromSemantics: false,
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
