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
      if (!mounted) return;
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
