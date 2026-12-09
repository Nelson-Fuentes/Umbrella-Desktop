import 'package:material_ui/material_ui.dart';

import '../errors/user_message.dart';
import 'icon_action.dart';
import 'state_card.dart';

class SearchableRepositoryList<T> extends StatefulWidget {
  const SearchableRepositoryList({
    super.key,
    required this.load,
    required this.labelOf,
    required this.itemBuilder,
    this.pageSize = 10,
    this.emptyLabel = 'No hay repositorios disponibles.',
    this.searchLabel = 'Buscar repositorio…',
    this.wrapResults,
  });

  final Future<List<T>> Function() load;
  final String Function(T) labelOf;
  final Widget Function(BuildContext, T) itemBuilder;
  final int pageSize;
  final String emptyLabel;
  final String searchLabel;
  final Widget Function(Widget)? wrapResults;

  @override
  State<SearchableRepositoryList<T>> createState() =>
      _SearchableRepositoryListState<T>();
}

class _SearchableRepositoryListState<T>
    extends State<SearchableRepositoryList<T>> {
  late var _repositories = widget.load();
  late int _visible = widget.pageSize;
  String _search = '';

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      TextField(
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          labelText: widget.searchLabel,
        ),
        onChanged: (value) => setState(() {
          _search = value.trim().toLowerCase();
          _visible = widget.pageSize;
        }),
      ),
      FutureBuilder(
        future: _repositories,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return StateCard.error(
              title: userMessage(snapshot.error!),
              actions: [
                IconAction(
                  label: 'Reintentar',
                  icon: Icons.refresh,
                  onPressed: () =>
                      setState(() => _repositories = widget.load()),
                ),
              ],
            );
          }
          if (!snapshot.hasData) {
            return const StateCard.loading(title: 'Cargando repositorios…');
          }
          final entries = snapshot.requireData
              .where(
                (entry) =>
                    widget.labelOf(entry).toLowerCase().contains(_search),
              )
              .toList();
          if (entries.isEmpty) {
            return StateCard.empty(
              title: _search.isEmpty
                  ? widget.emptyLabel
                  : 'Sin repositorios para esta búsqueda',
            );
          }
          final results = Column(
            spacing: widget.wrapResults == null ? 10 : 0,
            children: [
              for (final entry in entries.take(_visible))
                widget.itemBuilder(context, entry),
              if (entries.length > _visible)
                IconAction(
                  label: 'Cargar más repositorios',
                  icon: Icons.expand_more,
                  onPressed: () => setState(() => _visible += widget.pageSize),
                ),
            ],
          );
          return widget.wrapResults?.call(results) ?? results;
        },
      ),
    ],
  );
}
