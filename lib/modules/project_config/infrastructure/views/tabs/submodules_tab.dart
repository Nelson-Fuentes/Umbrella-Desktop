import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/typography.dart';
import '../../../../../app/theme/tokens.dart';
import '../../../../../shared/widgets/icon_action.dart';
import '../../../../../shared/widgets/state_card.dart';
import '../../../../../shared/widgets/status_chip.dart';
import '../../../../../shared/widgets/surface_card.dart';
import '../../../domain/entities/project_configuration.dart';
import '../dialogs/replace_repository_dialog.dart';
import '../widgets/submodule_list_item.dart';

class SubmodulesTab extends StatelessWidget {
  const SubmodulesTab({
    super.key,
    required this.submodules,
    this.specs,
    this.vault,
    this.vaultLink,
    this.onRescan,
    this.onUseAsVault,
    this.onLinkVaultFolder,
  });

  final List<RecognizedSubmodule> submodules;
  final RepositoryAddress? specs;
  final RepositoryAddress? vault;
  final VaultLink? vaultLink;
  final VoidCallback? onRescan;
  final Future<bool> Function(RepositoryAddress)? onUseAsVault;
  final Future<void> Function(String)? onLinkVaultFolder;

  @override
  Widget build(BuildContext context) {
    final codeModules = <RecognizedSubmodule>[];
    final vaultModules = <RecognizedSubmodule>[];
    final umbrella = specs;
    for (final module in submodules) {
      final link = vaultLink;
      final isVault = link != null
          ? link.submodule &&
                (link.location == module.path ||
                    link.location.startsWith('${module.path}/'))
          : umbrella != null &&
                module.githubRepository(umbrella)?.matches(vault) == true;
      (isVault ? vaultModules : codeModules).add(module);
    }
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: WorkspaceLayout.controlGap,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 10,
                children: [
                  Text(
                    'Submódulos reconocidos',
                    style: BrandTypography.sectionTitle,
                  ),
                  StatusChip(label: '${codeModules.length}'),
                ],
              ),
              IconAction(
                label: 'Actualizar lista de módulos',
                icon: Icons.refresh,
                onPressed: onRescan,
              ),
            ],
          ),
          if (codeModules.isEmpty)
            const StateCard.empty(
              title: 'No hay submódulos detectados.',
              compact: true,
            ),
          for (final module in codeModules) _moduleRow(context, module),
          Text(
            'Solo el primer nivel declarado en .gitmodules. La base de conocimiento no se lista como submódulo de código.',
            style: BrandTypography.caption,
          ),
          for (final module in vaultModules)
            SubmoduleListItem(submodule: module, isVault: true),
        ],
      ),
    );
  }

  Widget _moduleRow(BuildContext context, RecognizedSubmodule module) {
    final specs = this.specs;
    final address = specs == null ? null : module.githubRepository(specs);
    final isVault = address?.matches(vault) ?? false;
    return SubmoduleListItem(
      submodule: module,
      isVault: isVault,
      onUseAsVault: onLinkVaultFolder != null
          ? () => onLinkVaultFolder!(module.path)
          : address == null ||
                address.matches(specs) ||
                isVault ||
                onUseAsVault == null
          ? null
          : () async {
              if (vault case final current?) {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (_) => ReplaceRepositoryDialog(
                    current: current.fullName,
                    replacement: address.fullName,
                  ),
                );
                if (confirmed != true || !context.mounted) return;
              }
              await onUseAsVault!(address);
            },
    );
  }
}
