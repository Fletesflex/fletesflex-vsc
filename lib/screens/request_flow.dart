import 'package:flutter/material.dart';

import '../models/request_draft.dart';
import '../routes.dart';
import '../services/solicitudes_service.dart';
import '../theme/theme.dart';
import '../widgets/widgets.dart';

void goToRequesterHome(BuildContext context) => Navigator.of(context)
    .pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);

/// Second and later steps of a request form: they receive the [draft] built
/// so far as the route argument. Without it (page reloaded on web) there is
/// nothing to continue, so they go back to the requester home.
mixin RequestStep<T extends StatefulWidget> on State<T> {
  RequestDraft? draft;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final argument = ModalRoute.of(context)?.settings.arguments;
    if (argument is RequestDraft) {
      draft = argument;
      onDraftReady();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) goToRequesterHome(context);
      });
    }
  }

  @protected
  void onDraftReady() {}
}

/// Last step: loads the price from the database and publishes the request.
mixin RequestConfirmation<T extends StatefulWidget> on State<T>
    implements RequestStep<T> {
  int? price;
  String? _priceError;
  bool publishing = false;

  /// Where to go once published; receives the new request's id.
  String get publishedRoute;

  bool get canPublish => price != null && !publishing;

  @override
  void onDraftReady() => _loadPrice();

  Future<void> _loadPrice() async {
    setState(() {
      price = null;
      _priceError = null;
    });
    try {
      final quote =
          await SolicitudesService.quote(draft!.type, draft!.extraCodes);
      if (mounted) setState(() => price = quote);
    } on RequestFailure catch (failure) {
      if (mounted) setState(() => _priceError = failure.message);
    }
  }

  Future<void> publish() async {
    if (!canPublish) return;
    setState(() => publishing = true);
    try {
      final id = await SolicitudesService.publish(draft!, price: price!);
      // The request is already published: a failed upload doesn't undo it.
      String? photoProblem;
      if (draft!.photos.isNotEmpty) {
        try {
          await SolicitudesService.savePhotos(id, draft!.photos);
        } on RequestFailure {
          photoProblem = 'Se publicó, pero no pudimos subir las fotos.';
        }
      }
      if (!mounted) return;
      if (photoProblem != null) showFormMessage(context, photoProblem);
      Navigator.of(context).pushNamedAndRemoveUntil(
        publishedRoute,
        (route) => route.settings.name == AppRoutes.home,
        arguments: id,
      );
    } on RequestFailure catch (failure) {
      if (!mounted) return;
      setState(() => publishing = false);
      showFormMessage(context, failure.message);
      if (failure.priceChanged) await _loadPrice();
    }
  }

  /// [builder] with the price, or its loading / error state.
  Widget buildPrice(Widget Function(int price) builder) {
    if (price != null) return builder(price!);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: _priceError == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Text(
                  _priceError!,
                  style: AppTypography.body,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextLinkButton(label: 'Reintentar', onPressed: _loadPrice),
              ],
            ),
    );
  }
}

/// Screens that receive the [id] of what they show as the route argument.
/// Without it (page reloaded on web) they go back to the requester home.
mixin RouteId<T extends StatefulWidget> on State<T> {
  String? id;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final argument = ModalRoute.of(context)?.settings.arguments;
    if (argument is String) {
      id = argument;
      onIdReady();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) goToRequesterHome(context);
      });
    }
  }

  @protected
  void onIdReady();
}

/// The result of [future] through [builder], or its loading / error state.
///
/// Create the future with `..ignore()`: it may fail before the first build, and
/// the error is shown here anyway.
class LoadedView<T> extends StatelessWidget {
  const LoadedView({
    super.key,
    required this.future,
    required this.onRetry,
    required this.builder,
  });

  final Future<T> future;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(AppSpacing.lg),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          final error = snapshot.error;
          return EmptyMessage(
            text: error is RequestFailure
                ? error.message
                : 'Algo salió mal. Probá de nuevo.',
            actionLabel: 'Reintentar',
            onAction: onRetry,
          );
        }
        return builder(snapshot.data as T);
      },
    );
  }
}

/// Centered message with one action, for empty and error states.
class EmptyMessage extends StatelessWidget {
  const EmptyMessage({
    super.key,
    required this.text,
    required this.actionLabel,
    required this.onAction,
  });

  final String text;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Column(
        children: [
          Text(text, style: AppTypography.body, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.sm),
          TextLinkButton(label: actionLabel, onPressed: onAction),
        ],
      ),
    );
  }
}
