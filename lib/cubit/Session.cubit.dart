import 'package:flutter_bloc/flutter_bloc.dart';

class SessionState {
  final bool locked,
      secure,
      vaultError,
      prompting,
      sessionStarted,
      statusKnown,
      bootFailed;
  final String lockMode;
  const SessionState({
    this.locked = true,
    this.secure = true,
    this.vaultError = false,
    this.prompting = false,
    this.sessionStarted = false,
    this.statusKnown = false,
    this.bootFailed = false,
    this.lockMode = 'device',
  });

  SessionState copy({
    bool? locked,
    bool? secure,
    bool? vaultError,
    bool? prompting,
    bool? sessionStarted,
    bool? statusKnown,
    bool? bootFailed,
    String? lockMode,
  }) => SessionState(
    locked: locked ?? this.locked,
    secure: secure ?? this.secure,
    vaultError: vaultError ?? this.vaultError,
    prompting: prompting ?? this.prompting,
    sessionStarted: sessionStarted ?? this.sessionStarted,
    statusKnown: statusKnown ?? this.statusKnown,
    bootFailed: bootFailed ?? this.bootFailed,
    lockMode: lockMode ?? this.lockMode,
  );

  @override
  bool operator ==(Object o) =>
      o is SessionState &&
      o.locked == locked &&
      o.secure == secure &&
      o.vaultError == vaultError &&
      o.prompting == prompting &&
      o.sessionStarted == sessionStarted &&
      o.statusKnown == statusKnown &&
      o.bootFailed == bootFailed &&
      o.lockMode == lockMode;

  @override
  int get hashCode => Object.hash(
    locked,
    secure,
    vaultError,
    prompting,
    sessionStarted,
    statusKnown,
    bootFailed,
    lockMode,
  );
}

class SessionCubit extends Cubit<SessionState> {
  SessionCubit() : super(const SessionState());

  void set({
    bool? locked,
    bool? secure,
    bool? vaultError,
    bool? prompting,
    bool? sessionStarted,
    bool? statusKnown,
    bool? bootFailed,
    String? lockMode,
  }) {
    final n = state.copy(
      locked: locked,
      secure: secure,
      vaultError: vaultError,
      prompting: prompting,
      sessionStarted: sessionStarted,
      statusKnown: statusKnown,
      bootFailed: bootFailed,
      lockMode: lockMode,
    );
    if (n != state) emit(n);
  }
}
