import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../routes.dart';
import '../services/perfiles_service.dart';
import '../theme/theme.dart';
import '../widgets/widgets.dart';

/// Home screen, implemented from the Figma "Home" design
/// (file neRKyJz313WM7CEdoZdgGl, node 2:50), reusing the tokens in
/// `lib/theme/`.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _handleMudanzaTap(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.formularioPaso1);
  }

  void _handleFleteTap(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.fletePaso1);
  }

  void _handleMensajeriaTap(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.mensajeriaPaso1);
  }

  void _handleNotificationsTap(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.avisosSolicitante);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: const RequesterNavBar(current: RequesterTab.inicio),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.sectionGap),
                _Header(
                  onNotificationsTap: () => _handleNotificationsTap(context),
                ),
                const SizedBox(height: AppSpacing.sectionGap),
                const _SectionIntro(),
                const SizedBox(height: AppSpacing.lg),
                CategoryCard(
                  iconAsset: 'assets/icons/home_house.svg',
                  title: 'Mudanza',
                  description: 'Servicio completo: camión grande, y '
                      'ayudantes para cargar si los necesitás.',
                  badgeLabel: 'Recomendado',
                  selected: true,
                  onTap: () => _handleMudanzaTap(context),
                ),
                const SizedBox(height: AppSpacing.md),
                CategoryCard(
                  iconAsset: 'assets/icons/home_truck.svg',
                  title: 'Flete',
                  description: 'Solo vehículo. Ideal para llevar muebles '
                      'grandes sueltos o compras de corralón.',
                  onTap: () => _handleFleteTap(context),
                ),
                const SizedBox(height: AppSpacing.md),
                CategoryCard(
                  iconAsset: 'assets/icons/home_package.svg',
                  title: 'Mensajería',
                  description: 'Para objetos chicos, llaves, papeles. '
                      'Tarifas súper económicas.',
                  onTap: () => _handleMensajeriaTap(context),
                ),
                const SizedBox(height: AppSpacing.md),
                PillButton(
                  outlined: true,
                  label: 'Ver mis solicitudes',
                  onPressed: () =>
                      Navigator.of(context).pushNamed(AppRoutes.misSolicitudes),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatefulWidget {
  const _Header({required this.onNotificationsTap});

  final VoidCallback onNotificationsTap;

  @override
  State<_Header> createState() => _HeaderState();
}

class _HeaderState extends State<_Header> {
  final Future<String> _name = PerfilesService.myName();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            const CircleAvatar(
              radius: 20,
              backgroundImage:
                  AssetImage('assets/images/avatar_placeholder.png'),
            ),
            const SizedBox(width: AppSpacing.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Hola, bienvenido', style: AppTypography.greeting),
                FutureBuilder<String>(
                  future: _name,
                  builder: (context, snapshot) {
                    final name = snapshot.data ?? '';
                    if (name.isEmpty) return const SizedBox.shrink();
                    return Text(name, style: AppTypography.userName);
                  },
                ),
              ],
            ),
          ],
        ),
        _IconButton(
          iconAsset: 'assets/icons/bell_ring.svg',
          onTap: widget.onNotificationsTap,
        ),
      ],
    );
  }
}

class _IconButton extends StatelessWidget {
  const _IconButton({required this.iconAsset, required this.onTap});

  final String iconAsset;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.border, width: 1.5),
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: SvgPicture.asset(iconAsset, width: 20, height: 20),
      ),
    );
  }
}

class _SectionIntro extends StatelessWidget {
  const _SectionIntro();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('¿Qué necesitás trasladar hoy?', style: AppTypography.sectionTitle),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Elegí la opción que mejor se adapte a tu carga.',
          style: AppTypography.sectionSubtitle,
        ),
      ],
    );
  }
}
