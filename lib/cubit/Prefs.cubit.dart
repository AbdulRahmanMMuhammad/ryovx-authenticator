import 'package:flutter_bloc/flutter_bloc.dart';

class PrefsState {
  final String theme, lang, reauth, anim;
  const PrefsState({
    this.theme = 'system',
    this.lang = 'system',
    this.reauth = 'on',
    this.anim = 'on',
  });

  PrefsState copy({
    String? theme,
    String? lang,
    String? reauth,
    String? anim,
  }) => PrefsState(
    theme: theme ?? this.theme,
    lang: lang ?? this.lang,
    reauth: reauth ?? this.reauth,
    anim: anim ?? this.anim,
  );

  @override
  bool operator ==(Object o) =>
      o is PrefsState &&
      o.theme == theme &&
      o.lang == lang &&
      o.reauth == reauth &&
      o.anim == anim;

  @override
  int get hashCode => Object.hash(theme, lang, reauth, anim);
}

class PrefsCubit extends Cubit<PrefsState> {
  PrefsCubit() : super(const PrefsState());

  void set(String key, String value) => emit(switch (key) {
    'theme' => state.copy(theme: value),
    'lang' => state.copy(lang: value),
    'reauth' => state.copy(reauth: value),
    'anim' => state.copy(anim: value),
    _ => state,
  });
}
