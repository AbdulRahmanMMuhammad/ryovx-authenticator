import 'package:flutter_bloc/flutter_bloc.dart';

class TourState {
  final bool onboard, afterTransfer, pending;
  const TourState({
    this.onboard = false,
    this.afterTransfer = false,
    this.pending = false,
  });

  TourState copy({bool? onboard, bool? afterTransfer, bool? pending}) =>
      TourState(
        onboard: onboard ?? this.onboard,
        afterTransfer: afterTransfer ?? this.afterTransfer,
        pending: pending ?? this.pending,
      );

  @override
  bool operator ==(Object o) =>
      o is TourState &&
      o.onboard == onboard &&
      o.afterTransfer == afterTransfer &&
      o.pending == pending;

  @override
  int get hashCode => Object.hash(onboard, afterTransfer, pending);
}

class TourCubit extends Cubit<TourState> {
  TourCubit() : super(const TourState());

  void setOnboard(bool v) => emit(state.copy(onboard: v));
  void setAfterTransfer(bool v) => emit(state.copy(afterTransfer: v));
  void setPending(bool v) => emit(state.copy(pending: v));
  void clear() => emit(const TourState());
}
