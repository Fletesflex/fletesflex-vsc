import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/request_draft.dart';
import '../routes.dart';
import '../theme/theme.dart';
import '../utils/photo_picker.dart';
import '../widgets/widgets.dart';
import 'request_flow.dart';

/// Step 2 of the "Flete" request form (cargo inventory), implemented from
/// the Figma "flete-paso-2-inventario" design (file neRKyJz313WM7CEdoZdgGl,
/// node 40:4), reusing the tokens in `lib/theme/`.
class FletePaso2Screen extends StatefulWidget {
  const FletePaso2Screen({super.key});

  @override
  State<FletePaso2Screen> createState() => _FletePaso2ScreenState();
}

class _FletePaso2ScreenState extends State<FletePaso2Screen>
    with RequestStep {
  final List<CargoItem> _items = [];
  List<PickedPhoto> _photos = const [];

  Future<void> _handleAddItem() async {
    if (_items.length >= CargoItem.maxItems) {
      showFormMessage(context, 'Llegaste al máximo de objetos.');
      return;
    }
    final item = await addCargoItem(context);
    if (item != null && mounted) setState(() => _items.add(item));
  }

  void _handleNext() {
    if (_items.isEmpty) {
      showFormMessage(context, 'Agregá al menos un objeto.');
      return;
    }
    Navigator.of(context).pushNamed(
      AppRoutes.fleteConfirmacion,
      arguments: draft?.copyWith(
        items: List.of(_items),
        photos: _photos,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Nuevo flete',
      topBarStyle: TopBarStyle.centered,
      children: [
        const StepIndicator(
          current: 1,
          total: 3,
          style: StepIndicatorStyle.bars,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text('Paso 2: Tu carga', style: AppTypography.textAction),
        const SizedBox(height: AppSpacing.sectionGap),
        Text('¿Qué necesitás trasladar?', style: AppTypography.headline),
        const SizedBox(height: AppSpacing.sectionGap),
        for (var i = 0; i < _items.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          _InventoryCard(
            item: _items[i],
            onRemove: () => setState(() => _items.removeAt(i)),
          ),
        ],
        const SizedBox(height: AppSpacing.sectionGap),
        PillButton(
          outlined: true,
          leading: SvgPicture.asset(
            'assets/icons/plus.svg',
            width: 16,
            height: 16,
          ),
          label: 'Agregar objeto',
          onPressed: _handleAddItem,
        ),
        const SizedBox(height: AppSpacing.sectionGap),
        Text('FOTOS (OPCIONAL)', style: AppTypography.caps),
        const SizedBox(height: AppSpacing.xs),
        PhotoSlots(onChanged: (photos) => _photos = photos),
        const SizedBox(height: AppSpacing.sectionGap),
        Text(
          'Con esta info los transportistas saben qué vehículo necesitás.',
          style: AppTypography.cardDescription,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.sectionGap),
        PillButton(
          label: 'Siguiente',
          onPressed: _handleNext,
        ),
      ],
    );
  }
}

/// White rounded card showing a cargo item's name/size and a delete
/// button (one row in the "¿Qué necesitás trasladar?" list).
class _InventoryCard extends StatelessWidget {
  const _InventoryCard({required this.item, required this.onRemove});

  final CargoItem item;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      borderWidth: 0,
      borderColor: Colors.transparent,
      radius: AppRadius.xl,
      elevatedShadow: true,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.iconSurface,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: SvgPicture.asset(
              'assets/icons/box.svg',
              width: 24,
              height: 24,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name, style: AppTypography.userName),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  '${item.size.label} · Cantidad: ${item.quantity}',
                  style: AppTypography.itemSubtitle,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          InkResponse(
            onTap: onRemove,
            radius: 18,
            child: Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.iconSurface,
                shape: BoxShape.circle,
              ),
              child: SvgPicture.asset(
                'assets/icons/trash.svg',
                width: 16,
                height: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
