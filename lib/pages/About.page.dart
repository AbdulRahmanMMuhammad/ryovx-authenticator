import 'package:flutter/material.dart';

import 'Base.page.dart';
import '../utils/Legal.utils.dart';
import '../utils/Glass.utils.dart';
import '../utils/Shared.utils.dart';
import '../utils/Tour.utils.dart';

class AboutPage extends BasePage {
  const AboutPage({super.key, required super.vm});

  @override
  String get pageName => 'about';

  @override
  Widget build(BuildContext context) {
    final l = vm.l;
    return Tour.scope(
      4,
      (tc) => GPage(
        title: l.t('m_about'),
        backLabel: l.t('back'),
        children: [
          Tour.step(
            Tour.aboutCard,
            l.page('tour'),
            'tour_about',
            Glass(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: ExcludeSemantics(
                      child: Image.asset(
                        'assets/logo.png',
                        height: 110,
                        color: accentFg,
                        colorBlendMode: BlendMode.srcIn,
                        filterQuality: FilterQuality.high,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l.t('app'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  hintText(context, l.t('about_body')),
                  const SizedBox(height: 14),
                  hintText(context, l.t('ab_dev'), size: 13),
                  Text(
                    l.t('ab_name'),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (l.t('ab_name_ar') != l.t('ab_name'))
                    Text(
                      l.t('ab_name_ar'),
                      style: TextStyle(
                        fontSize: 14,
                        color: Theme.of(context).hintColor,
                      ),
                    ),
                  const SizedBox(height: 10),
                  hintText(context, l.t('ab_own'), size: 13),
                  const SizedBox(height: 6),
                  hintText(context, l.t('ab_country'), size: 13),
                  const SizedBox(height: 10),
                  legalLinks(context, vm),
                  const SizedBox(height: 10),
                  const SizedBox(height: 4),
                  hintText(context, l.t('ab_copy'), size: 13),
                  const SizedBox(height: 10),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: hintText(context, '1.0.0 (30)', size: 13),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
