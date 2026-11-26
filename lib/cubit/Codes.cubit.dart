import 'package:flutter_bloc/flutter_bloc.dart';

import '../utils/Vm.utils.dart';

class CodesState {
  final List<Item> items;
  final Map<String, CodeInfo> codes;
  final int rev;
  const CodesState({
    this.items = const [],
    this.codes = const {},
    this.rev = 0,
  });

  CodesState copy({List<Item>? items, Map<String, CodeInfo>? codes}) =>
      CodesState(
        items: items ?? this.items,
        codes: codes ?? this.codes,
        rev: rev + 1,
      );

  @override
  bool operator ==(Object o) => o is CodesState && o.rev == rev;

  @override
  int get hashCode => rev;
}

class CodesCubit extends Cubit<CodesState> {
  CodesCubit() : super(const CodesState());

  void setItems(List<Item> v) => emit(state.copy(items: v));
  void setCodes(Map<String, CodeInfo> v) => emit(state.copy(codes: v));
  void bump() => emit(state.copy());
}
