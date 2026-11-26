import 'package:flutter/services.dart' show TextInputFormatter;
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/access_policy.dart';

String accessError(AppLocalizations l10n, AccessException error) =>
    switch (error.issue) {
      AccessIssue.invalidInput => l10n.accessInvalidInput,
      AccessIssue.invalidCredential => l10n.accessInvalidCredential,
      AccessIssue.throttled =>
        error.retryAfter == null
            ? l10n.accessThrottled
            : l10n.accessRetryAfter(
                (error.retryAfter!.inMilliseconds + 999) ~/ 1000,
              ),
      AccessIssue.busy => l10n.accessBusy,
      AccessIssue.unavailable => l10n.accessUnavailable,
    };

final class AccessSecretField extends StatelessWidget {
  const AccessSecretField({
    required this.controller,
    required this.label,
    required this.enabled,
    this.pin = false,
    this.maxCodeUnits = 256,
    this.onSubmit,
    this.focusNode,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final bool enabled;
  final bool pin;
  final int maxCodeUnits;
  final VoidCallback? onSubmit;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    focusNode: focusNode,
    enabled: enabled,
    obscureText: true,
    // Reject the entire invalid edit rather than silently truncating a secret
    // (which could authenticate a valid prefix of an oversized pasted value).
    inputFormatters: [
      TextInputFormatter.withFunction((oldValue, newValue) {
        final text = newValue.text;
        if (text.length > (pin ? 8 : maxCodeUnits) ||
            (pin && !RegExp(r'^[0-9]*$').hasMatch(text))) {
          return oldValue;
        }
        return newValue;
      }),
    ],
    autocorrect: false,
    enableSuggestions: false,
    enableIMEPersonalizedLearning: false,
    smartDashesType: SmartDashesType.disabled,
    smartQuotesType: SmartQuotesType.disabled,
    keyboardType: pin ? TextInputType.number : TextInputType.visiblePassword,
    textInputAction: onSubmit == null
        ? TextInputAction.next
        : TextInputAction.done,
    onSubmitted: onSubmit == null ? null : (_) => onSubmit!(),
    decoration: InputDecoration(labelText: label),
  );
}

final class AccessFeedback extends StatelessWidget {
  const AccessFeedback(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
      ),
    ),
  );
}
