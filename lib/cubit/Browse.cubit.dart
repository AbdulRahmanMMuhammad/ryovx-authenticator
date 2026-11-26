import 'package:flutter_bloc/flutter_bloc.dart';

class BrowseState {
  final String view, sort;
  const BrowseState({this.view = 'list', this.sort = 'added'});

  BrowseState copy({String? view, String? sort}) =>
      BrowseState(view: view ?? this.view, sort: sort ?? this.sort);

  @override
  bool operator ==(Object o) =>
      o is BrowseState && o.view == view && o.sort == sort;

  @override
  int get hashCode => Object.hash(view, sort);
}

class BrowseCubit extends Cubit<BrowseState> {
  BrowseCubit() : super(const BrowseState());

  void setView(String v) => emit(state.copy(view: v));
  void setSort(String s) => emit(state.copy(sort: s));
}
