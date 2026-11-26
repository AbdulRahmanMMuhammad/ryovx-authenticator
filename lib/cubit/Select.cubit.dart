import 'package:flutter_bloc/flutter_bloc.dart';

class ListState {
  final String query, filter, openSvc;
  final Set<String> selected;
  const ListState({
    this.query = '',
    this.filter = '',
    this.openSvc = '',
    this.selected = const {},
  });

  ListState copy({
    String? query,
    String? filter,
    String? openSvc,
    Set<String>? selected,
  }) => ListState(
    query: query ?? this.query,
    filter: filter ?? this.filter,
    openSvc: openSvc ?? this.openSvc,
    selected: selected ?? this.selected,
  );
}

class ListCubit extends Cubit<ListState> {
  ListCubit() : super(const ListState());

  void setQuery(String v) {
    if (v != state.query) emit(state.copy(query: v));
  }

  void setFilter(String v) {
    if (v != state.filter) emit(state.copy(filter: v));
  }

  void setOpenSvc(String v) {
    if (v != state.openSvc) emit(state.copy(openSvc: v));
  }

  void toggle(String id) {
    final s = {...state.selected};
    s.contains(id) ? s.remove(id) : s.add(id);
    emit(state.copy(selected: Set.unmodifiable(s)));
  }

  void select(Iterable<String> ids) =>
      emit(state.copy(selected: Set.unmodifiable({...state.selected, ...ids})));

  void deselect(Iterable<String> ids) => emit(
    state.copy(
      selected: Set.unmodifiable(state.selected.difference(ids.toSet())),
    ),
  );

  void clear() {
    if (state.selected.isNotEmpty) emit(state.copy(selected: const {}));
  }

  void keep(bool Function(String) f) => emit(
    state.copy(selected: Set.unmodifiable(state.selected.where(f).toSet())),
  );
}
