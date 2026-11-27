import 'package:flutter/material.dart';

import 'Pw.page.dart';
import 'AutofillCard.dart';
import 'Base.page.dart';
import '../utils/Tour.utils.dart';
import '../utils/Glass.utils.dart';
import '../utils/Shared.utils.dart';
import '../utils/Vm.utils.dart';

class SettingsPage extends BasePage {
  const SettingsPage({super.key, required super.vm});

  @override
  String get pageName => 'settings';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final l = vm.l;
        const themes = ['light', 'dark', 'system'];
        const langs = ['system', 'en', 'ar', 'ja', 'zh', 'ru'];
        return Tour.scope(
          3,
          (tc) => GPage(
            title: l.t('settings'),
            backLabel: l.t('back'),
            trailing: Tour.help(tc, vm, [
              Tour.stApp,
              Tour.stSec,
              Tour.stA11y,
              Tour.stDanger,
            ]),
            children: [
              Tour.step(
                Tour.stApp,
                l.page('tour'),
                'tour_st_app',
                Glass(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.t('theme'),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Seg(
                        labels: [
                          l.t('th_light'),
                          l.t('th_dark'),
                          l.t('th_dyn'),
                        ],
                        index: themes.indexOf(vm.theme).clamp(0, 2),
                        onChanged: (i) => vm.setPref('theme', themes[i]),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        l.t('language'),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (var i = 0; i < langs.length; i++)
                            Press(
                              onTap: () => vm.setPref('lang', langs[i]),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  color: vm.lang == langs[i]
                                      ? accent
                                      : accent.withValues(alpha: .12),
                                ),
                                child: Text(
                                  [
                                    l.t('system'),
                                    'English',
                                    'العربية',
                                    '日本語',
                                    '中文',
                                    'Русский',
                                  ][i],
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: vm.lang == langs[i]
                                        ? Colors.white
                                        : accentFg,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          l.t('anim_t'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(l.t('anim_s')),
                        value: vm.anim == 'on',
                        onChanged: (v) => vm.setPref('anim', v ? 'on' : 'off'),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          l.t('big_t'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(l.t('big_s')),
                        value: vm.big == 'on',
                        onChanged: (v) => vm.setPref('big', v ? 'on' : 'off'),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          l.t('haptic_t'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(l.t('haptic_s')),
                        value: vm.haptic == 'on',
                        onChanged: (v) {
                          vm.setPref('haptic', v ? 'on' : 'off');
                          if (v) vm.buzz();
                        },
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          l.t('hide_t'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(l.t('hide_s')),
                        value: vm.hide == 'on',
                        onChanged: (v) => vm.setPref('hide', v ? 'on' : 'off'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Tour.step(
                Tour.stSec,
                l.page('tour'),
                'tour_st_sec',
                Glass(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.t('set_sec'),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Seg(
                        labels: [
                          l.t('sec_none_t'),
                          l.t('sec_dev_t'),
                          l.t('sec_pw_t'),
                        ],
                        semantic: [
                          l.t('sec_none'),
                          l.t('sec_dev'),
                          l.t('sec_pw'),
                        ],
                        index: vm.noLock ? 0 : (vm.pwMode ? 2 : 1),
                        onChanged: (i) {
                          final cur = vm.noLock ? 0 : (vm.pwMode ? 2 : 1);
                          if (i == cur || vm.lockBusy) return;
                          if (!vm.pwMode && i != 2) {
                            vm.setLock(i == 0 ? 'none' : 'device').then((r) {
                              if (r != null && r.isNotEmpty) vm.say(r);
                            });
                            return;
                          }
                          push(
                            context,
                            PwPage(
                              vm: vm,
                              kind: i == 2
                                  ? 'enable'
                                  : (i == 1 ? 'disable' : 'none'),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                      hintText(
                        context,
                        vm.noLock
                            ? l.t('sec_none_s')
                            : (vm.pwMode ? l.t('sec_pw_s') : l.t('sec_dev_s')),
                        size: 13,
                      ),
                      if (vm.pwMode) ...[
                        const SizedBox(height: 12),
                        GButton(
                          l.t('pw_chg'),
                          () => push(context, PwPage(vm: vm, kind: 'change')),
                          primary: false,
                        ),
                      ],
                      const SizedBox(height: 8),
                      if (!vm.noLock)
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            l.t('sec_re'),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(l.t('sec_re_s')),
                          value: vm.reauth == 'on',
                          onChanged: (v) =>
                              vm.setPref('reauth', v ? 'on' : 'off'),
                        ),
                      if (!vm.noLock) ...[
                        const SizedBox(height: 8),
                        Text(
                          l.t('ltime_t'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        hintText(context, l.t('ltime_s'), size: 13),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final o in const [
                              ('now', 'lt_now'),
                              ('15', 'lt_15'),
                              ('60', 'lt_60'),
                              ('300', 'lt_300'),
                              ('900', 'lt_900'),
                              ('1800', 'lt_1800'),
                              ('3600', 'lt_3600'),
                              ('never', 'lt_never'),
                            ])
                              ChoiceChip(
                                label: Text(l.t(o.$2)),
                                selected: vm.ltime == o.$1,
                                onSelected: (_) => vm.setPref('ltime', o.$1),
                              ),
                          ],
                        ),
                        if (vm.ltime == 'never') ...[
                          const SizedBox(height: 6),
                          hintText(context, l.t('lt_never_w'), size: 13),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Tour.step(
                Tour.stA11y,
                l.page('tour'),
                'tour_st_a11y',
                AutofillCard(vm: vm),
              ),
              const SizedBox(height: 14),
              Tour.step(
                Tour.stDanger,
                l.page('tour'),
                'tour_st_danger',
                Glass(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.t('danger_title'),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: kRed,
                        ),
                      ),
                      const SizedBox(height: 8),
                      hintText(context, l.t('danger_body'), size: 14),
                      const SizedBox(height: 12),
                      GButton(
                        l.t('danger_btn'),
                        () => _erase(context),
                        primary: false,
                        danger: true,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _erase(BuildContext context) async {
    final l = vm.l;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.t('danger_title')),
        content: Text(l.t('danger_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l.t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l.t('danger_btn'), style: const TextStyle(color: kRed)),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final pw = await askAppPw(context, vm, force: true);
    if (pw == null) return;
    final e = await vm.eraseAll(appPw: pw);
    vm.say(e ?? l.t('danger_done'));
  }
}
