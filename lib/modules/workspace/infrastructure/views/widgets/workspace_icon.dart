import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

enum WorkspaceGlyph {
  add('<path d="M12 5v14M5 12h14"/>'),
  search('<circle cx="11" cy="11" r="7"/><path d="m21 21-4.35-4.35"/>'),
  folder(
    '<path d="M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2Z"/>',
  ),
  grid(
    '<rect x="3" y="3" width="7" height="7" rx="1"/><rect x="14" y="3" width="7" height="7" rx="1"/><rect x="14" y="14" width="7" height="7" rx="1"/><rect x="3" y="14" width="7" height="7" rx="1"/>',
  ),
  wrench(
    '<path d="M14.7 6.3a1 1 0 0 0 0 1.4l1.6 1.6a1 1 0 0 0 1.4 0l3.1-3.1a4 4 0 0 1-5.1 5.1L7 20l-3-3 8.7-8.7a4 4 0 0 1 5.1-5.1Z"/>',
  ),
  more(
    '<circle cx="5" cy="12" r="1.5"/><circle cx="12" cy="12" r="1.5"/><circle cx="19" cy="12" r="1.5"/>',
  ),
  book(
    '<path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20M6.5 2H20v20H6.5A2.5 2.5 0 0 1 4 19.5v-15A2.5 2.5 0 0 1 6.5 2Z"/>',
  ),
  info('<circle cx="12" cy="12" r="10"/><path d="M12 16v-4m0-4h.01"/>'),
  chevron('<path stroke-width="2.4" d="m6 9 6 6 6-6"/>'),
  barChart('<path d="M4 4v16h16M8 16v-4m4 4V8m4 8V5"/>'),
  check('<path d="m5 12 4 4L19 6"/>'),
  alertCircle(
    '<circle cx="12" cy="12" r="10"/><path d="M12 8v4m0 4h.01"/>',
  ),
  externalLink(
    '<path d="M13 5h6v6m0-6-9 9m7-1v5a1 1 0 0 1-1 1H6a1 1 0 0 1-1-1V8a1 1 0 0 1 1-1h5"/>',
  ),
  trash(
    '<path d="M3 6h18M8 6V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2m3 0-1 14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2L4 6"/>',
  );

  const WorkspaceGlyph(this.shape);
  final String shape;
}

class WorkspaceIcon extends StatelessWidget {
  const WorkspaceIcon(
    this.glyph, {
    super.key,
    required this.size,
    required this.color,
  });

  final WorkspaceGlyph glyph;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SvgPicture.string(
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" '
    'fill="none" stroke="#000" stroke-width="2" stroke-linecap="round" '
    'stroke-linejoin="round">${glyph.shape}</svg>',
    width: size,
    height: size,
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    excludeFromSemantics: true,
  );
}
