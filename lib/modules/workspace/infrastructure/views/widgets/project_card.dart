import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../../shared/widgets/icon_action.dart';
import '../../../../../shared/widgets/project_list_card.dart';
import '../../../../../shared/widgets/notice.dart';
import '../../../domain/entities/project.dart';

class ProjectCard extends StatelessWidget {
  const ProjectCard({super.key, required this.project, required this.onAdd});

  final Project project;
  final VoidCallback onAdd;

  Future<void> _openGitHub(BuildContext context) async {
    final uri = Uri.tryParse(project.htmlUrl);
    if (uri != null && uri.scheme == 'https' && uri.host.isNotEmpty) {
      try {
        if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
      } on Exception {
        // Show the same feedback if the platform cannot open the URL.
      }
    }

    if (!context.mounted) return;
    Notice.show(context, title: 'No pudimos abrir el proyecto en GitHub');
  }

  String _metadata() {
    final visibility = switch (project.visibility) {
      ProjectVisibility.publico => 'Público',
      ProjectVisibility.privado => 'Privado',
    };
    return [project.owner, visibility, 'admin'].join(' · ');
  }

  @override
  Widget build(BuildContext context) => ProjectListCard(
    inline: true,
    title: project.title,
    detail: _metadata(),
    actions: [
      IconAction(
        label: 'Abrir ${project.title} en GitHub',
        icon: Icons.open_in_new,
        onPressed: () => _openGitHub(context),
      ),
      IconAction(
        label: 'Agregar a Umbrella',
        icon: Icons.add,
        onPressed: onAdd,
      ),
    ],
  );
}
