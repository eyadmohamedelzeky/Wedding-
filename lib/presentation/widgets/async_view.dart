import 'package:flutter/material.dart';

import '../../core/api_exception.dart';
import '../../l10n/app_localizations.dart';
import '../state/load_state.dart';

/// The one place a screen decides what "nothing yet" looks like.
///
/// Every list and detail screen wraps its body in this, so there is no state
/// that renders a blank white page: loading shows a spinner, a failure shows
/// the reason plus a retry, and an empty result shows an icon and a hint.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    super.key,
    required this.state,
    required this.builder,
    this.emptyIcon = Icons.inbox_outlined,
    this.emptyTitle,
    this.emptyHint,
    this.onRetry,
  });

  final LoadState<T> state;
  final Widget Function(BuildContext context, T data) builder;
  final IconData emptyIcon;
  final String? emptyTitle;
  final String? emptyHint;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    if (state.isLoading && state.data == null) {
      return const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()));
    }

    if (state.isFailure && state.data == null) {
      return _ErrorBox(
        message: errorMessage(context, state.error),
        onRetry: onRetry,
      );
    }

    if (state.isEmpty) {
      return _EmptyBox(
        icon: emptyIcon,
        title: emptyTitle ?? l10n.catalogueEmpty,
        hint: emptyHint,
      );
    }

    final data = state.data;
    if (data == null) {
      return const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()));
    }

    return builder(context, data);
  }

  /// Turns the API's machine code into words the person can act on.
  static String errorMessage(BuildContext context, Object? error) {
    final l10n = AppLocalizations.of(context);
    final code = error is ApiException ? error.code : '';
    switch (code) {
      case 'NETWORK_ERROR':
        return l10n.errorNetwork;
      case 'UNAUTHENTICATED':
        return l10n.errorUnauthorized;
      case 'PERMISSION_DENIED':
      case 'NOT_A_MEMBER':
        return l10n.errorForbidden;
      case 'NOT_FOUND':
        return l10n.errorNotFound;
      case 'PLAN_LIMIT_REACHED':
        return l10n.errorPlanLimit;
      default:
        return l10n.errorGeneric;
    }
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_outlined, size: 40, color: theme.colorScheme.error),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              FilledButton.tonal(onPressed: onRetry, child: Text(l10n.errorRetry)),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyBox extends StatelessWidget {
  const _EmptyBox({required this.icon, required this.title, this.hint});

  final IconData icon;
  final String title;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: theme.colorScheme.outline),
            const SizedBox(height: 12),
            Text(title, textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
            if (hint != null) ...[
              const SizedBox(height: 6),
              Text(
                hint!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.outline),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
