import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../data/server_info_repository.dart';

/// Accueil provisoire : logo + état de la connexion à l'API.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final serverInfo = ref.watch(serverInfoProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('KnowledgeKeeper')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SvgPicture.asset('assets/images/logo.svg', height: 120),
              const SizedBox(height: 24),
              Text('Welcome to KnowledgeKeeper', style: textTheme.headlineSmall),
              const SizedBox(height: 32),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: serverInfo.when(
                    loading: () => const _StatusRow(
                      icon: SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      label: 'Connecting to the server…',
                    ),
                    data: (info) => _StatusRow(
                      icon: const Icon(Icons.check_circle, color: AppColors.success),
                      label: 'Connected to ${info.apiName} ${info.version}',
                    ),
                    error: (error, _) => Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _StatusRow(
                          icon: const Icon(Icons.error, color: AppColors.danger),
                          label: error is ApiException ? error.message : 'Unable to reach the server.',
                        ),
                        const SizedBox(height: 8),
                        Text(AppConfig.apiBaseUrl, style: textTheme.bodySmall),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: () => ref.invalidate(serverInfoProvider),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.icon, required this.label});

  final Widget icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        icon,
        const SizedBox(width: 12),
        Flexible(child: Text(label)),
      ],
    );
  }
}
