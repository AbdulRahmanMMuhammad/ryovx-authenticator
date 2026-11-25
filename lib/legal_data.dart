const Map<String, List<(String, String, bool)>> legalData = {
  'ar': [
    (r'''Ryovx Authenticator''', r'''''', true),
    (
      r'''اتفاقية ترخيص المستخدم النهائي''',
      r'''الإصدار 1.0. تسري اعتباراً من تاريخ الإصدار الأول لهذه النسخة من التطبيق.''',
      true,
    ),
    (
      r'''1. الأطراف والتعريفات''',
      r'''1.1 «المطوِّر» هو عبدالرحمن محمد ربيع أحمد، مؤسس Ryovx ومالكها ومطوِّر التطبيق. و«Ryovx» اسم التطبيق وعلامته ومنتجاته ذات الصلة.
1.2 «التطبيق» هو Ryovx Authenticator لنظام Android، بما في ذلك شيفرته وتصميمه وشعاره ونصوصه وترجماته وأي تحديثات له.
1.3 «أنت» هو الفرد الذي يثبّت التطبيق أو يستخدمه.
1.4 «الاستخدام الشخصي» هو استخدام فرد على جهازه الخاص لحساباته الخاصة، بما في ذلك حسابات العمل. والموظف أو العضو في جهة ما الذي يختار استخدام التطبيق بمفرده يُعدّ مستخدماً شخصياً.
1.5 «الاستخدام المؤسسي» هو اعتماد التطبيق أو نشره من قبل شركة أو جهة بوصفها كلاً أو لأفرادها.''',
      false,
    ),
    (
      r'''2. القبول''',
      r'''بتثبيت التطبيق أو فتحه أو استخدامه فإنك توافق على هذه الاتفاقية. وإن لم توافق فلا تثبّت التطبيق ولا تستخدمه. وعند تعديل الاتفاقية يطلب منك التطبيق قبول النسخة الجديدة قبل المتابعة.''',
      false,
    ),
    (
      r'''3. الترخيص''',
      r'''3.1 يمنحك المطوِّر ترخيصاً محدوداً شخصياً قابلاً للإلغاء وغير حصري وغير قابل للتحويل لتثبيت التطبيق واستخدامه على الأجهزة التي تملكها أو تتحكم بها، للاستخدام الشخصي فقط.
3.2 التطبيق مرخَّص وليس مبيعاً. وكل حق لم يُمنح صراحةً فهو محفوظ.
3.3 لا يشمل هذا الترخيص الاستخدام المؤسسي. ويتطلب الاستخدام المؤسسي اتفاقاً مستقلاً لتطبيق Ryovx Enterprise Authenticator، وهو منتج مستقل له شروطه الخاصة. وللاستفسار عنه استخدم قناة التواصل الواردة في المادة 13.''',
      false,
    ),
    (
      r'''4. القيود''',
      r'''باستثناء الحقوق التي يمنحك إياها القانون المعمول به ولا يجوز الاتفاق على استبعادها، لا يجوز لك ولا يجوز لك السماح لغيرك بما يلي:
(أ) نسخ التطبيق أو بيعه أو تأجيره أو ترخيصه من الباطن أو توزيعه أو نشره أو إتاحته للآخرين؛
(ب) فك تجميع التطبيق أو تفكيكه أو الهندسة العكسية له أو محاولة استخراج شيفرته المصدرية أو خوارزمياته أو تصميم التشفير فيه أو موارده؛
(ج) تعديل التطبيق أو إعادة تغليفه أو إعادة توقيعه أو إنشاء أعمال مشتقة منه؛
(د) إزالة أي إشعار بالملكية أو الاسم أو الشعار أو تغييره أو إخفاؤه؛
(هـ) الالتفاف على أي ميزة للأمان أو القفل أو الترخيص أو سلامة التطبيق أو تعطيلها أو التدخل فيها؛
(و) استخدام التطبيق استخداماً مؤسسياً؛
(ز) استخدام اسم Ryovx أو شعارها أو أيقونتها على نحو يوحي بأنك المطوِّر أو أن المطوِّر يزكّيك.''',
      false,
    ),
    (
      r'''5. الملكية والملكية الفكرية''',
      r'''5.1 التطبيق واسمه وشعاره وأيقونته وتصميمه ونصوصه وترجماته مملوكة للمطوِّر. حقوق النشر © 2020-2026 Ryovx. جميع الحقوق محفوظة.
5.2 حساباتك ومفاتيحك السرية وسائر بياناتك التي تضيفها إلى التطبيق تبقى ملكاً لك. ولا تمنح هذه الاتفاقية المطوِّر أي ملكية لها.
5.3 أسماء المنتجات الأخرى، ومنها Google Authenticator وGoogle Play، مملوكة لأصحابها. والتطبيق غير تابع لهم ولا مزكّى منهم.''',
      false,
    ),
    (
      r'''6. مسؤولياتك''',
      r'''6.1 أنت مسؤول عن جهازك وقفل شاشته وكلمة مرور التطبيق وعن سلامة أي ملف أو رمز QR تصدّره.
6.2 قفل التطبيق اختياري. وإن اخترت عدم استخدام قفل فإن كل من يستطيع فتح التطبيق على جهازك وهو مفتوح يستطيع رؤية رموزك.
6.3 إن اخترت كلمة مرور للتطبيق فلا يستطيع المطوِّر استعادتها. وإن نسيتها فلا يمكن استرجاع الرموز المخزَّنة في التطبيق.
6.4 احتفظ برموز الاسترداد ونسخ احتياطية لكل حساب يهمّك، في مكان منفصل عن التطبيق.
6.5 يجب ألا تضيف إلا حسابات يحق لك استخدامها، وأن تلتزم بشروط الخدمات التي تنتمي إليها تلك الحسابات.''',
      false,
    ),
    (
      r'''7. النقل والتصدير''',
      r'''7.1 يستطيع التطبيق تصدير رموزك بصيغة تقرؤها تطبيقات مصادقة أخرى، وبصيغة محمية لا يقرؤها إلا التطبيق. وأنت من يختار وقت التصدير ووجهته.
7.2 يمكن لأي شخص يحصل على تصدير بالصيغة المتوافقة مع التطبيقات الأخرى أن يستخدمه. فتعامل معه كما تتعامل مع السر نفسه.
7.3 قد تُستبعد بعض الحسابات من التصدير لأن الصيغة المستهدفة لا تدعمها. ويعرض التطبيق عدد الحسابات المستبعدة.''',
      false,
    ),
    (
      r'''8. التحديثات وتغيير التطبيق''',
      r'''يجوز للمطوِّر تحديث التطبيق أو أي ميزة فيه أو تغييرها أو تعليقها أو إيقافها في أي وقت. وقد تغيّر التحديثات طريقة عمل التطبيق. واستمرارك في الاستخدام بعد التحديث قبول منك له.''',
      false,
    ),
    (
      r'''9. الخصوصية''',
      r'''يخضع استخدامك للتطبيق كذلك لسياسة الخصوصية الخاصة بـ Ryovx Authenticator، وهي جزء من هذه الاتفاقية.''',
      false,
    ),
    (
      r'''10. إخلاء الضمانات''',
      r'''إلى أقصى حد يسمح به القانون، يُقدَّم التطبيق «كما هو» و«حسب توافره». ولا يضمن المطوِّر أن يعمل التطبيق دون انقطاع أو أخطاء أو أن يكون مأموناً من كل هجوم أو أن يعمل على كل جهاز. ولا يمكن لأي برنامج أن يضمن أماناً مطلقاً. ولا يقيّد شيء في هذه الاتفاقية أي ضمان أو حق لك بحكم القانون لا يجوز استبعاده.''',
      false,
    ),
    (
      r'''11. حدود المسؤولية''',
      r'''إلى أقصى حد يسمح به القانون، لا يتحمل المطوِّر مسؤولية الخسائر غير المباشرة أو التبعية، ولا فقدان الوصول إلى الحسابات أو الرموز أو البيانات أو الأرباح الناشئ عن استخدام التطبيق أو عدم القدرة على استخدامه، بما في ذلك ما ينشأ عن جهاز مفقود أو مسروق أو مخترَق أو مفتوح الصلاحيات، أو كلمة مرور منسية، أو رمز أو تصدير شاركته مع غيرك. ولا يستبعد شيء في هذه الاتفاقية مسؤولية لا يجوز استبعادها أو الحد منها قانوناً، ومنها المسؤولية عن العمد والخطأ الجسيم.''',
      false,
    ),
    (
      r'''12. الإنهاء''',
      r'''12.1 يجوز لك التوقف عن استخدام التطبيق في أي وقت بإزالته. وتؤدي الإزالة إلى حذف البيانات التي خزّنها التطبيق على جهازك.
12.2 ينتهي الترخيص تلقائياً إذا أخللت بهذه الاتفاقية. ويجوز للمطوِّر إنهاؤه كذلك عند الإخلال.
12.3 تبقى المواد 4 و5 و10 و11 وهذه المادة سارية بعد الإنهاء.''',
      false,
    ),
    (r'''13. التواصل''', r'''واتساب: https://wa.me/@MsgRyovx''', false),
    (
      r'''14. أحكام عامة''',
      r'''14.1 إذا اعتُبر أي حكم من أحكام هذه الاتفاقية باطلاً فتبقى سائر الأحكام نافذة.
14.2 تمثّل هذه الاتفاقية الاتفاق الكامل بينك وبين المطوِّر بشأن التطبيق، وتحل محل النسخ السابقة.''',
      false,
    ),
    (r'''Ryovx Authenticator''', r'''''', true),
    (
      r'''سياسة الخصوصية''',
      r'''الإصدار 1.0. تسري اعتباراً من تاريخ الإصدار الأول لهذه النسخة من التطبيق.''',
      true,
    ),
    (
      r'''1. الجهة المسؤولة''',
      r'''طوّر التطبيق ويملكه عبدالرحمن محمد ربيع أحمد، مؤسس Ryovx ومالكها («المطوِّر»). للتواصل: واتساب، https://wa.me/@MsgRyovx.''',
      false,
    ),
    (
      r'''2. ملخص''',
      r'''ينشئ Ryovx Authenticator رموز المصادقة لمرة واحدة على جهازك. ولا يوجد فيه نظام حسابات ولا خادم خاص به ولا تحليلات ولا إعلانات ولا تتبّع. وتبقى حساباتك ومفاتيحك السرية في خزنة مشفّرة على جهازك، ولا تغادره إلا حين تختار تصديرها أو نقلها.''',
      false,
    ),
    (
      r'''3. المعلومات التي يتعامل معها التطبيق''',
      r'''- الحسابات التي تضيفها: اسم الخدمة واسم الحساب والمفتاح السري ونوع الرمز وإعداداته والوسوم التي تنشئها.
- إعداداتك: اللغة والمظهر ونمط القفل والخيارات المرتبطة به.
- موافقتك على نسخة الاتفاقية الحالية.
- النص المقروء من رمز QR تمسحه أو من رابط تلصقه لإضافة حساب أو استيراده.
يُخزَّن كل ذلك على جهازك، ولا يتلقاه المطوِّر.''',
      false,
    ),
    (
      r'''4. الأذونات''',
      r'''يطلب التطبيق إذن القياسات الحيوية ليتحقق Android من بصمتك أو وجهك عند استخدام قفل الجهاز. ولا يطلب إذن الكاميرا إلا حين تختار مسح رمز QR، ويحق لك رفضه وإضافة الحسابات بإدخالها أو لصقها. ولا يطلب التطبيق إذن الإنترنت. ولا يتلقى التطبيق بياناتك الحيوية، فالتحقق يتم بواسطة Android.''',
      false,
    ),
    (
      r'''5. مسح رمز QR''',
      r'''عند مسح رمز QR يستخدم التطبيق الكاميرا داخل التطبيق. وتُقرأ إطارات الكاميرا في ذاكرة الجهاز للعثور على الرمز، ولا تُحفظ ولا تُرسل إلى أي جهة. ولا يحتفظ التطبيق إلا بنص الرمز الذي تختار إضافته أو استيراده.''',
      false,
    ),
    (
      r'''6. كيف تُحمى بياناتك''',
      r'''6.1 الخزنة مشفّرة على الجهاز.
6.2 تختار في الإعدادات طريقة فتح الخزنة: دون قفل، أو قفل الجهاز، أو كلمة مرور للتطبيق.
- دون قفل: تُشفَّر الخزنة بمفتاح يحتفظ به Android، لكن التطبيق يفتح دون طلب تحقق، فكل من يستطيع فتح التطبيق على هاتفك وهو مفتوح يرى رموزك.
- قفل الجهاز: يتطلب فتح الخزنة قفل شاشة جهازك أو القياسات الحيوية.
- كلمة مرور للتطبيق: تُشفَّر الخزنة بمفتاح مشتق من كلمة مرورك باستخدام PBKDF2-HMAC-SHA256 بعدد 600000 تكرار والتشفير AES-256-GCM. ويجب ألا تقل كلمة المرور عن 10 أحرف. وتؤدي المحاولات الخاطئة المتكررة إلى تأخيرات متزايدة. ولا يستطيع المطوِّر استعادة كلمة المرور، وإن نسيتها فلا يمكن استرجاع الرموز المخزَّنة.
6.3 إذا كان القفل مفعّلاً وكان خيار «التحقق مجدداً للإجراءات الحساسة» مفعّلاً، يطلب التطبيق منك التحقق مرة أخرى قبل إظهار مفتاح أو تصديره أو حذفه. ودون قفل لا يوجد تحقق إضافي.
6.4 يخفي التطبيق محتواه عن لقطات الشاشة وعن عرض التطبيقات الأخيرة، ويوقف النسخ الاحتياطي السحابي لبياناته في Android.
6.5 لا يوجد برنامج آمن تماماً. وقد يؤدي فقدان الجهاز أو فتح صلاحياته أو إصابته إلى انكشاف رموزك.''',
      false,
    ),
    (
      r'''7. التصدير والنقل''',
      r'''عند تصدير الرموز أو نقلها تذهب البيانات إلى حيث ترسلها. وتستخدم التصديرات المتوافقة صيغة تقرؤها تطبيقات مصادقة أخرى، فكل من يلتقط رمز QR أو الملف يستطيع استخدام رموزك. أما تصدير Ryovx المحمي فمشفّر بعبارة مرور تختارها. ولا يتلقى المطوِّر التصديرات.''',
      false,
    ),
    (
      r'''8. المشاركة والإفصاح''',
      r'''لا يجمع المطوِّر بياناتك الشخصية ولا يبيعها ولا يؤجرها ولا يشاركها، لأن التطبيق لا يرسلها خارج الجهاز. ولا يحتوي التطبيق على إعلانات أو تحليلات. ويعالج Android والشركة المصنّعة لجهازك بيانات وفق سياساتهما حين تستخدم ميزات تعتمد عليهما، كالقياسات الحيوية والكاميرا.''',
      false,
    ),
    (
      r'''9. التواصل مع المطوِّر''',
      r'''إذا تواصلت مع المطوِّر عبر واتساب فإن واتساب وMeta تعالجان رسالتك وفق شروطهما وسياسة خصوصيتهما، وسيطّلع المطوِّر على ما ترسله. فلا ترسل مفاتيح سرية ولا رموزاً ولا كلمات مرور.''',
      false,
    ),
    (
      r'''10. الاحتفاظ والحذف''',
      r'''تبقى البيانات على جهازك حتى تحذف الحسابات من التطبيق أو تزيل التطبيق. وتؤدي إزالته إلى حذف الخزنة والإعدادات. أما الملفات المصدَّرة ورموز QR التي أنشأتها فتبقى حيث حفظتها أو عرضتها، وعليك حذفها بنفسك.''',
      false,
    ),
    (
      r'''11. حقوقك''',
      r'''لأن المطوِّر لا يحتفظ بأي من بياناتك، فإن الاطلاع والتصحيح والحذف تتم بواسطتك داخل التطبيق. وإن كان لديك سؤال عن هذه السياسة أو أردت ممارسة حق يقرره القانون المعمول به فتواصل مع المطوِّر عبر المادة 1.''',
      false,
    ),
    (
      r'''12. التعديلات على هذه السياسة''',
      r'''إذا تغيّرت طريقة تعامل التطبيق مع البيانات، ينشر المطوِّر نسخة جديدة ويطلب منك التطبيق قبولها قبل المتابعة.''',
      false,
    ),
  ],
  'en': [
    (r'''Ryovx Authenticator''', r'''''', true),
    (
      r'''End User License Agreement''',
      r'''Version 1.0. Effective from the date of first release of this version of the App.''',
      true,
    ),
    (
      r'''1. Parties and definitions''',
      r'''1.1 "Developer" means AbdulRahman Muhammad Rabie Ahmed (عبدالرحمن محمد ربيع أحمد), the founder, owner and developer of Ryovx and of the App. "Ryovx" is the name and brand of the App and of its related products.
1.2 "App" means Ryovx Authenticator for Android, including its code, design, logo, text, translations and any updates.
1.3 "You" means the individual who installs or uses the App.
1.4 "Personal Use" means use by an individual, on that individual's own device, for that individual's own accounts, including work accounts. An employee or member of an organization who chooses to use the App on his or her own is a personal user.
1.5 "Business Use" means adoption or deployment of the App by a company or other organization as a whole or for its people.''',
      false,
    ),
    (
      r'''2. Acceptance''',
      r'''By installing, opening or using the App, You agree to this Agreement. If You do not agree, do not install or use the App. When this Agreement changes, the App asks You to accept the new version before You continue.''',
      false,
    ),
    (
      r'''3. License''',
      r'''3.1 The Developer grants You a limited, personal, revocable, non-exclusive and non-transferable license to install and use the App on devices that You own or control, for Personal Use only.
3.2 The App is licensed, not sold. All rights not expressly granted are reserved.
3.3 Business Use is not licensed under this Agreement. Business Use requires a separate agreement for Ryovx Enterprise Authenticator, which is a separate product with its own terms. To ask about it, use the contact channel in section 13.''',
      false,
    ),
    (
      r'''4. Restrictions''',
      r'''Except where applicable law gives You a right that cannot be excluded by agreement, You may not, and may not allow anyone else to:
(a) copy, sell, rent, lease, sublicense, distribute, publish or otherwise make the App available to others;
(b) decompile, disassemble, reverse engineer or attempt to extract the source code, algorithms, encryption design or assets of the App;
(c) modify, repackage, re-sign or create derivative works of the App;
(d) remove, change or hide any notice of ownership, name or logo;
(e) circumvent, disable or interfere with any security, locking, licensing or integrity feature of the App;
(f) use the App for Business Use;
(g) use the name Ryovx, its logo or its icon in a way that suggests You are the Developer or are endorsed by the Developer.''',
      false,
    ),
    (
      r'''5. Ownership and intellectual property''',
      r'''5.1 The App, its name, logo, icon, design, text and translations are owned by the Developer. Copyright (c) 2020-2026 Ryovx. All rights reserved.
5.2 Your accounts, secret keys and other data that You add to the App remain Yours. This Agreement gives the Developer no ownership of them.
5.3 Other product names, including Google Authenticator and Google Play, belong to their owners. The App is not affiliated with or endorsed by them.''',
      false,
    ),
    (
      r'''6. Your responsibilities''',
      r'''6.1 You are responsible for Your device, its screen lock, Your app password and the safety of any exported file or QR code.
6.2 App locking is optional. If You choose no lock, anyone who can open the App on Your unlocked device can see Your codes.
6.3 If You choose an app password, the Developer cannot recover it. If You forget it, the codes stored in the App cannot be recovered.
6.4 Keep recovery codes and backups for every account that matters to You, in a place separate from the App.
6.5 You must add only accounts that You are entitled to use, and You must comply with the terms of the services those accounts belong to.''',
      false,
    ),
    (
      r'''7. Transfers and exports''',
      r'''7.1 The App can export Your codes in a format that other authenticator apps can read, and in a protected format that only the App can read. You choose when to export and where the result goes.
7.2 An export in the interoperable format can be used by anyone who obtains it. Treat it as You would treat the secret itself.
7.3 Some accounts may be skipped in an export because the target format does not support them. The App shows how many were skipped.''',
      false,
    ),
    (
      r'''8. Updates and changes to the App''',
      r'''The Developer may update, change, suspend or discontinue the App or any feature at any time. Updates may change how the App works. Continued use after an update is Your acceptance of it.''',
      false,
    ),
    (
      r'''9. Privacy''',
      r'''Your use of the App is also governed by the Ryovx Authenticator Privacy Policy, which forms part of this Agreement.''',
      false,
    ),
    (
      r'''10. Disclaimer of warranties''',
      r'''To the maximum extent permitted by law, the App is provided "as is" and "as available". The Developer does not warrant that the App will be uninterrupted, error free or secure against every attack, or that it will work on every device. No software can guarantee absolute security. Nothing in this Agreement limits any warranty or right that You have by law and that cannot be excluded.''',
      false,
    ),
    (
      r'''11. Limitation of liability''',
      r'''To the maximum extent permitted by law, the Developer is not liable for indirect or consequential loss, or for loss of access to accounts, loss of codes, loss of data or loss of profit arising from the use of or the inability to use the App, including loss caused by a lost, stolen, rooted or compromised device, a forgotten app password, or a code or export that You shared. Nothing in this Agreement excludes or limits liability that cannot be excluded or limited by law, including liability for intent or gross fault.''',
      false,
    ),
    (
      r'''12. Termination''',
      r'''12.1 You may stop using the App at any time by uninstalling it. Uninstalling removes the data the App stored on Your device.
12.2 The license ends automatically if You breach this Agreement. The Developer may also end it for a breach.
12.3 Sections 4, 5, 10, 11 and this section continue after termination.''',
      false,
    ),
    (r'''13. Contact''', r'''WhatsApp: https://wa.me/@MsgRyovx''', false),
    (
      r'''14. General''',
      r'''14.1 If a provision of this Agreement is held invalid, the remaining provisions stay in force.
14.2 This Agreement is the whole agreement between You and the Developer about the App and replaces earlier versions.''',
      false,
    ),
    (r'''Ryovx Authenticator''', r'''''', true),
    (
      r'''Privacy Policy''',
      r'''Version 1.0. Effective from the date of first release of this version of the App.''',
      true,
    ),
    (
      r'''1. Who is responsible''',
      r'''The App is developed and owned by AbdulRahman Muhammad Rabie Ahmed (عبدالرحمن محمد ربيع أحمد), who publishes it under the Ryovx brand (the "Developer"). Contact: WhatsApp, https://wa.me/@MsgRyovx.''',
      false,
    ),
    (
      r'''2. Summary''',
      r'''Ryovx Authenticator creates one-time codes on Your device. It has no account system, no server of its own, and no analytics, advertising or tracking. Your accounts and secret keys stay in an encrypted vault on Your device. They leave the device only when You choose to export or transfer them.''',
      false,
    ),
    (
      r'''3. Information the App handles''',
      r'''- Accounts that You add: service name, account name, secret key, code type and settings, and tags that You create.
- Your settings: language, theme, lock mode and related options.
- Your acceptance of the current Agreement version.
- Text read from a QR code that You scan, or a link that You paste, to add or import an account.
All of this is stored on Your device. The Developer does not receive it.''',
      false,
    ),
    (
      r'''4. Permissions''',
      r'''The App requests the biometric permission so that Android can verify Your fingerprint or face when You use device lock. The App requests the camera permission only when You choose to scan a QR code, and You can refuse it and add accounts by entering or pasting them instead. The App does not request internet permission. The App does not receive Your biometric data; Android performs the check.''',
      false,
    ),
    (
      r'''5. QR scanning''',
      r'''When You scan a QR code, the App uses the camera inside the App. Camera frames are read in the device's memory to find the code. They are not saved and not sent anywhere. The App keeps only the text of the code that You choose to add or import.''',
      false,
    ),
    (
      r'''6. How Your data is protected''',
      r'''6.1 The vault is encrypted on the device.
6.2 You choose how the vault is opened in Settings: no lock, device lock, or an app password.
- With no lock, the vault is encrypted with a key held by Android, but the App opens without a prompt. Anyone who can open the App on Your unlocked phone can see Your codes.
- With device lock, opening the vault requires Your device screen lock or biometrics.
- With an app password, the vault is encrypted with a key derived from Your password using PBKDF2-HMAC-SHA256 with 600,000 iterations and AES-256-GCM. The password must have at least 10 characters. Repeated wrong attempts cause increasing delays. The Developer cannot recover the password, and if You forget it the stored codes cannot be recovered.
6.3 If the lock is on and "ask again for sensitive actions" is on, the App asks You to authenticate again before revealing a key, exporting or deleting. With no lock, there is no extra authentication.
6.4 The App hides its content from screenshots and from the recent-apps view, and turns off Android cloud backup of its data.
6.5 No software is perfectly secure. A lost, rooted or infected device may expose Your codes.''',
      false,
    ),
    (
      r'''7. Export and transfer''',
      r'''When You export or transfer codes, the data goes where You send it. Interoperable exports use a format that other authenticator apps read, so anyone who captures the QR code or file can use Your codes. A Ryovx protected export is encrypted with a passphrase You choose. The Developer does not receive exports.''',
      false,
    ),
    (
      r'''8. Sharing and disclosure''',
      r'''The Developer does not collect, sell, rent or share Your personal data, because the App does not send it off the device. The App contains no advertising or analytics. Android and Your device maker process data under their own policies when You use features that rely on them, such as biometrics and the camera.''',
      false,
    ),
    (
      r'''9. Contacting the Developer''',
      r'''If You contact the Developer through WhatsApp, WhatsApp and Meta process Your message under their own terms and privacy policy, and the Developer will see what You send. Do not send secret keys, codes or passwords.''',
      false,
    ),
    (
      r'''10. Retention and deletion''',
      r'''Data stays on Your device until You delete the accounts in the App or uninstall the App. Uninstalling removes the vault and settings. Exported files and QR codes that You created remain where You saved or showed them, and You must delete them Yourself.''',
      false,
    ),
    (
      r'''11. Your rights''',
      r'''Because the Developer holds none of Your data, access, correction and deletion are done by You inside the App. If You have a question about this policy or want to exercise a right under applicable law, contact the Developer through section 1.''',
      false,
    ),
    (
      r'''12. Changes to this policy''',
      r'''If the way the App handles data changes, the Developer will publish a new version and the App will ask You to accept it before You continue.''',
      false,
    ),
  ],
  'ja': [
    (r'''Ryovx Authenticator''', r'''''', true),
    (r'''エンドユーザー使用許諾契約''', r'''バージョン 1.0。本バージョンのアプリの初回リリース日から有効です。''', true),
    (
      r'''1. 当事者と定義''',
      r'''1.1 「開発者」とは、Ryovx の創設者・所有者であり本アプリの開発者である アブドゥルラフマン・ムハンマド・ラビー・アハメド (عبدالرحمن محمد ربيع أحمد) をいいます。「Ryovx」は、本アプリおよび関連製品の名称およびブランドです。
1.2 「本アプリ」とは、Android 向け Ryovx Authenticator をいい、そのコード、デザイン、ロゴ、文章、翻訳およびすべてのアップデートを含みます。
1.3 「お客様」とは、本アプリをインストールまたは使用する個人をいいます。
1.4 「個人利用」とは、個人が自分の端末で自分のアカウントのために使用することをいい、業務用アカウントを含みます。企業その他の組織の従業員または構成員が、自らの判断で単独で本アプリを使用する場合は、個人利用者とみなします。
1.5 「法人利用」とは、企業その他の組織が、全体としてまたはその構成員のために本アプリを採用または展開することをいいます。''',
      false,
    ),
    (
      r'''2. 同意''',
      r'''本アプリをインストール、起動または使用することにより、お客様は本契約に同意したものとします。同意しない場合は、インストールも使用もしないでください。本契約が変更された場合、本アプリは、お客様が続行する前に新しいバージョンへの同意を求めます。''',
      false,
    ),
    (
      r'''3. ライセンス''',
      r'''3.1 開発者は、お客様に対し、お客様が所有または管理する端末に本アプリをインストールして使用するための、個人利用に限定された、取消可能で、非独占的かつ譲渡不能な限定ライセンスを付与します。
3.2 本アプリは販売されるものではなく、使用を許諾されるものです。明示的に付与されていない権利はすべて留保されます。
3.3 法人利用は本契約のライセンスに含まれません。法人利用には、独立した製品である Ryovx Enterprise Authenticator に関する別の契約が必要であり、同製品には独自の条件があります。お問い合わせには、第13条の連絡手段をご利用ください。''',
      false,
    ),
    (
      r'''4. 制限''',
      r'''お客様は、適用法により契約で排除できない権利が認められている場合を除き、次のことをしてはならず、また他者にさせてはなりません。
(a) 本アプリの複製、販売、貸与、リース、再許諾、配布、公開、または他者への提供。
(b) 本アプリの逆コンパイル、逆アセンブル、リバースエンジニアリング、またはソースコード、アルゴリズム、暗号設計もしくはリソースの抽出の試み。
(c) 本アプリの改変、再パッケージ、再署名、または二次的著作物の作成。
(d) 所有権表示、名称またはロゴの削除、変更または隠蔽。
(e) 本アプリのセキュリティ、ロック、ライセンスまたは完全性に関する機能の回避、無効化または妨害。
(f) 法人利用のための本アプリの使用。
(g) お客様が開発者であるかのように、または開発者の承認を受けているかのように示唆する形での、Ryovx の名称、ロゴまたはアイコンの使用。''',
      false,
    ),
    (
      r'''5. 所有権と知的財産''',
      r'''5.1 本アプリ、その名称、ロゴ、アイコン、デザイン、文章および翻訳は開発者が所有します。Copyright (c) 2020-2026 Ryovx. All rights reserved.
5.2 お客様が本アプリに追加したアカウント、秘密鍵その他のデータはお客様のものです。本契約は、それらに対する所有権を開発者に与えるものではありません。
5.3 Google Authenticator や Google Play を含む他の製品名は、各所有者に帰属します。本アプリは、それらと提携しておらず、それらの承認も受けていません。''',
      false,
    ),
    (
      r'''6. お客様の責任''',
      r'''6.1 お客様は、ご自身の端末、その画面ロック、アプリのパスワード、およびエクスポートしたファイルや QR コードの安全に責任を負います。
6.2 アプリのロックは任意です。ロックを使用しない場合、ロック解除された端末で本アプリを開ける人は誰でもコードを見ることができます。
6.3 アプリのパスワードを設定した場合、開発者はそれを復元できません。忘れた場合、本アプリに保存されたコードは復元できません。
6.4 重要なアカウントのリカバリーコードとバックアップを、本アプリとは別の場所に保管してください。
6.5 お客様は、使用する権利のあるアカウントのみを追加し、それらのアカウントが属するサービスの規約を遵守しなければなりません。''',
      false,
    ),
    (
      r'''7. 転送とエクスポート''',
      r'''7.1 本アプリは、他の認証アプリが読み取れる形式と、本アプリだけが読み取れる保護された形式で、コードをエクスポートできます。エクスポートの時期と送信先はお客様が選びます。
7.2 他のアプリと互換性のある形式のエクスポートは、入手した誰でも使用できます。秘密情報そのものと同様に扱ってください。
7.3 エクスポート先の形式が対応していないため、一部のアカウントはエクスポートされない場合があります。本アプリは、除外された件数を表示します。''',
      false,
    ),
    (
      r'''8. アップデートとアプリの変更''',
      r'''開発者は、いつでも本アプリまたはその機能を更新、変更、停止または終了することができます。アップデートにより本アプリの動作が変わる場合があります。アップデート後も使用を続けた場合、お客様はそれに同意したものとみなされます。''',
      false,
    ),
    (
      r'''9. プライバシー''',
      r'''本アプリの使用には、本契約の一部である Ryovx Authenticator プライバシーポリシーも適用されます。''',
      false,
    ),
    (
      r'''10. 保証の否認''',
      r'''法律で認められる最大限の範囲で、本アプリは「現状有姿」かつ「提供可能な範囲」で提供されます。開発者は、本アプリが中断なく、誤りなく動作すること、あらゆる攻撃に対して安全であること、またはすべての端末で動作することを保証しません。絶対的な安全性を保証できるソフトウェアはありません。本契約のいかなる規定も、法律上お客様に認められ、排除できない保証または権利を制限するものではありません。''',
      false,
    ),
    (
      r'''11. 責任の制限''',
      r'''法律で認められる最大限の範囲で、開発者は、本アプリの使用または使用不能から生じる間接損害または結果的損害、ならびにアカウント、コード、データへのアクセスの喪失および逸失利益について責任を負いません。これには、端末の紛失、盗難、侵害、ルート化、アプリのパスワードの失念、またはお客様が共有したコードやエクスポートに起因する損失を含みます。本契約のいかなる規定も、法律上排除または制限できない責任(故意または重大な過失による責任を含みます)を排除または制限するものではありません。''',
      false,
    ),
    (
      r'''12. 終了''',
      r'''12.1 お客様は、本アプリをアンインストールすることにより、いつでも使用を停止できます。アンインストールすると、本アプリが端末に保存したデータは削除されます。
12.2 お客様が本契約に違反した場合、ライセンスは自動的に終了します。開発者も、違反を理由にこれを終了させることができます。
12.3 第4条、第5条、第10条、第11条および本条は、終了後も有効です。''',
      false,
    ),
    (r'''13. 連絡先''', r'''WhatsApp: https://wa.me/@MsgRyovx''', false),
    (
      r'''14. 一般条項''',
      r'''14.1 本契約のいずれかの規定が無効とされた場合でも、その他の規定は有効に存続します。
14.2 本契約は、本アプリに関するお客様と開発者との間の完全な合意であり、従前のバージョンに代わるものです。''',
      false,
    ),
    (r'''Ryovx Authenticator''', r'''''', true),
    (r'''プライバシーポリシー''', r'''バージョン 1.0。本バージョンのアプリの初回リリース日から有効です。''', true),
    (
      r'''1. 責任者''',
      r'''本アプリは、Ryovx の創設者・所有者である アブドゥルラフマン・ムハンマド・ラビー・アハメド (عبدالرحمن محمد ربيع أحمد)(「開発者」)が開発し、所有しています。連絡先: WhatsApp、https://wa.me/@MsgRyovx。''',
      false,
    ),
    (
      r'''2. 概要''',
      r'''Ryovx Authenticator は、お客様の端末上でワンタイムコードを生成します。アカウント制度、独自のサーバー、分析、広告、トラッキングはありません。アカウントと秘密鍵は、端末上の暗号化された保管庫に保存され、お客様がエクスポートまたは転送を選んだ場合にのみ端末の外に出ます。''',
      false,
    ),
    (
      r'''3. アプリが扱う情報''',
      r'''- お客様が追加するアカウント: サービス名、アカウント名、秘密鍵、コードの種類と設定、お客様が作成するタグ。
- お客様の設定: 言語、テーマ、ロック方式および関連オプション。
- 現行バージョンの契約への同意。
- お客様がスキャンした QR コード、または貼り付けたリンクから読み取ったテキスト(アカウントの追加またはインポートのため)。
これらはすべてお客様の端末に保存されます。開発者は受け取りません。''',
      false,
    ),
    (
      r'''4. 権限''',
      r'''本アプリは、端末ロックの使用時に Android が指紋または顔を確認できるよう、生体認証の権限を要求します。カメラの権限は、お客様が QR コードのスキャンを選んだときにのみ要求します。拒否した場合は、アカウントを入力または貼り付けで追加できます。本アプリはインターネットの権限を要求しません。本アプリはお客様の生体情報を受け取りません。確認は Android が行います。''',
      false,
    ),
    (
      r'''5. QR コードのスキャン''',
      r'''QR コードをスキャンするとき、本アプリはアプリ内のカメラを使用します。カメラのフレームは、コードを見つけるために端末のメモリ上で読み取られます。保存されず、どこにも送信されません。本アプリが保持するのは、お客様が追加またはインポートすることを選んだコードのテキストのみです。''',
      false,
    ),
    (
      r'''6. データの保護方法''',
      r'''6.1 保管庫は端末上で暗号化されます。
6.2 設定で、保管庫の開き方を選びます。ロックなし、端末ロック、またはアプリのパスワードです。
- ロックなし: 保管庫は Android が保持する鍵で暗号化されますが、本アプリは確認なしで開きます。ロック解除された端末で本アプリを開ける人は誰でもコードを見ることができます。
- 端末ロック: 保管庫を開くには、端末の画面ロックまたは生体認証が必要です。
- アプリのパスワード: 保管庫は、PBKDF2-HMAC-SHA256(反復回数 600,000 回)と AES-256-GCM を用いて、パスワードから導出した鍵で暗号化されます。パスワードは 10 文字以上でなければなりません。誤入力が繰り返されると、待ち時間が段階的に長くなります。開発者はパスワードを復元できず、忘れた場合、保存されたコードは復元できません。
6.3 ロックが有効で「機密性の高い操作で再認証する」が有効な場合、本アプリは、鍵の表示、エクスポートまたは削除の前に再度認証を求めます。ロックなしの場合、追加の認証はありません。
6.4 本アプリは、スクリーンショットや最近使ったアプリの表示から内容を隠し、Android のクラウドバックアップによるデータの保存を無効にします。
6.5 完全に安全なソフトウェアはありません。端末の紛失、ルート化または感染により、コードが漏えいする可能性があります。''',
      false,
    ),
    (
      r'''7. エクスポートと転送''',
      r'''コードをエクスポートまたは転送すると、データはお客様が送った先に渡ります。互換形式のエクスポートは他の認証アプリが読み取れる形式を使用するため、QR コードやファイルを入手した人は誰でもコードを使用できます。Ryovx の保護されたエクスポートは、お客様が選ぶパスフレーズで暗号化されます。開発者はエクスポートを受け取りません。''',
      false,
    ),
    (
      r'''8. 共有と開示''',
      r'''本アプリはデータを端末の外に送信しないため、開発者はお客様の個人データを収集、販売、貸与または共有しません。本アプリには広告や分析は含まれません。生体認証やカメラなど、Android や端末メーカーに依存する機能をお客様が使用する場合、それらは各社のポリシーに従ってデータを処理します。''',
      false,
    ),
    (
      r'''9. 開発者への連絡''',
      r'''WhatsApp で開発者に連絡した場合、WhatsApp と Meta はそれぞれの規約とプライバシーポリシーに従ってメッセージを処理し、開発者はお客様が送った内容を見ることになります。秘密鍵、コード、パスワードは送らないでください。''',
      false,
    ),
    (
      r'''10. 保持と削除''',
      r'''データは、お客様が本アプリでアカウントを削除するか、本アプリをアンインストールするまで端末に残ります。アンインストールすると、保管庫と設定は削除されます。お客様が作成したエクスポートファイルや QR コードは、保存または表示した場所に残るため、お客様ご自身で削除してください。''',
      false,
    ),
    (
      r'''11. お客様の権利''',
      r'''開発者はお客様のデータを保有していないため、閲覧、訂正および削除は、お客様が本アプリ内で行います。本ポリシーに関するご質問や、適用法に基づく権利の行使については、第1条の連絡先から開発者にご連絡ください。''',
      false,
    ),
    (
      r'''12. 本ポリシーの変更''',
      r'''本アプリのデータの取扱いが変わる場合、開発者は新しいバージョンを公開し、本アプリはお客様が続行する前に同意を求めます。''',
      false,
    ),
  ],
  'ru': [
    (r'''Ryovx Authenticator''', r'''''', true),
    (
      r'''Лицензионное соглашение с конечным пользователем''',
      r'''Версия 1.0. Действует с даты первого выпуска этой версии приложения.''',
      true,
    ),
    (
      r'''1. Стороны и определения''',
      r'''1.1 «Разработчик» означает Абдуррахман Мухаммад Раби Ахмед (عبدالرحمن محمد ربيع أحمد), основателя и владельца Ryovx и разработчика Приложения. «Ryovx» является названием и брендом Приложения и связанных с ним продуктов.
1.2 «Приложение» означает Ryovx Authenticator для Android, включая его код, дизайн, логотип, тексты, переводы и любые обновления.
1.3 «Вы» означает физическое лицо, которое устанавливает или использует Приложение.
1.4 «Личное использование» означает использование физическим лицом на собственном устройстве для собственных учётных записей, включая рабочие. Работник или участник организации, который по собственному решению самостоятельно использует Приложение, считается личным пользователем.
1.5 «Корпоративное использование» означает принятие или развёртывание Приложения компанией или иной организацией в целом либо для её сотрудников.''',
      false,
    ),
    (
      r'''2. Принятие условий''',
      r'''Устанавливая, открывая или используя Приложение, Вы соглашаетесь с настоящим Соглашением. Если Вы не согласны, не устанавливайте и не используйте Приложение. При изменении Соглашения Приложение предложит Вам принять новую версию, прежде чем Вы продолжите.''',
      false,
    ),
    (
      r'''3. Лицензия''',
      r'''3.1 Разработчик предоставляет Вам ограниченную, личную, отзывную, неисключительную и непередаваемую лицензию на установку и использование Приложения на устройствах, которыми Вы владеете или которые контролируете, только для личного использования.
3.2 Приложение предоставляется по лицензии, а не продаётся. Все права, прямо не предоставленные, сохраняются за Разработчиком.
3.3 Корпоративное использование не охватывается лицензией по настоящему Соглашению. Для него требуется отдельное соглашение на Ryovx Enterprise Authenticator, который является самостоятельным продуктом со своими условиями. Для обращения используйте канал связи, указанный в разделе 13.''',
      false,
    ),
    (
      r'''4. Ограничения''',
      r'''За исключением прав, которые предоставляет Вам применимое законодательство и от которых нельзя отказаться по соглашению, Вы не вправе, и не вправе позволять другим:
(а) копировать, продавать, сдавать в аренду, сублицензировать, распространять, публиковать Приложение или иным образом предоставлять его другим лицам;
(б) декомпилировать, дизассемблировать, подвергать обратной разработке Приложение или пытаться извлечь его исходный код, алгоритмы, криптографическую схему или ресурсы;
(в) изменять, перепаковывать, повторно подписывать Приложение или создавать его производные произведения;
(г) удалять, изменять или скрывать уведомления о правах, название или логотип;
(д) обходить, отключать или нарушать любые функции безопасности, блокировки, лицензирования или целостности Приложения;
(е) использовать Приложение для корпоративного использования;
(ж) использовать название, логотип или значок Ryovx так, чтобы создавалось впечатление, что Вы являетесь Разработчиком или одобрены им.''',
      false,
    ),
    (
      r'''5. Права собственности и интеллектуальная собственность''',
      r'''5.1 Приложение, его название, логотип, значок, дизайн, тексты и переводы принадлежат Разработчику. Copyright (c) 2020-2026 Ryovx. Все права защищены.
5.2 Учётные записи, секретные ключи и иные данные, которые Вы добавляете в Приложение, остаются Вашими. Настоящее Соглашение не передаёт Разработчику права на них.
5.3 Названия других продуктов, включая Google Authenticator и Google Play, принадлежат их владельцам. Приложение не связано с ними и не одобрено ими.''',
      false,
    ),
    (
      r'''6. Ваша ответственность''',
      r'''6.1 Вы отвечаете за своё устройство, его блокировку экрана, пароль приложения и сохранность любых экспортированных Вами файлов или QR-кодов.
6.2 Блокировка приложения необязательна. Если Вы выберете вариант без блокировки, любой, кто может открыть Приложение на Вашем разблокированном устройстве, увидит Ваши коды.
6.3 Если Вы задали пароль приложения, Разработчик не может его восстановить. Если Вы его забудете, коды, хранящиеся в Приложении, восстановить будет невозможно.
6.4 Храните резервные коды и копии для каждой важной учётной записи отдельно от Приложения.
6.5 Вы должны добавлять только те учётные записи, которыми Вы вправе пользоваться, и соблюдать условия сервисов, к которым они относятся.''',
      false,
    ),
    (
      r'''7. Перенос и экспорт''',
      r'''7.1 Приложение может экспортировать Ваши коды в формате, который читают другие приложения-аутентификаторы, и в защищённом формате, который может прочитать только Приложение. Время экспорта и место назначения выбираете Вы.
7.2 Экспортом в совместимом формате может воспользоваться любой, кто его получил. Обращайтесь с ним как с самим секретом.
7.3 Некоторые учётные записи могут быть пропущены при экспорте, потому что целевой формат их не поддерживает. Приложение показывает, сколько записей пропущено.''',
      false,
    ),
    (
      r'''8. Обновления и изменения Приложения''',
      r'''Разработчик вправе в любое время обновлять, изменять, приостанавливать или прекращать Приложение или любую его функцию. Обновления могут изменить работу Приложения. Продолжение использования после обновления означает Ваше согласие с ним.''',
      false,
    ),
    (
      r'''9. Конфиденциальность''',
      r'''Использование Вами Приложения регулируется также Политикой конфиденциальности Ryovx Authenticator, которая является частью настоящего Соглашения.''',
      false,
    ),
    (
      r'''10. Отказ от гарантий''',
      r'''В максимальной степени, разрешённой законом, Приложение предоставляется «как есть» и «по мере доступности». Разработчик не гарантирует, что Приложение будет работать бесперебойно и без ошибок, будет защищено от любой атаки или будет работать на каждом устройстве. Ни одна программа не может гарантировать абсолютную безопасность. Ничто в настоящем Соглашении не ограничивает гарантии или права, которые принадлежат Вам по закону и от которых нельзя отказаться.''',
      false,
    ),
    (
      r'''11. Ограничение ответственности''',
      r'''В максимальной степени, разрешённой законом, Разработчик не несёт ответственности за косвенные убытки или убытки, являющиеся следствием, а также за потерю доступа к учётным записям, потерю кодов, данных или прибыли, возникшие в связи с использованием Приложения или невозможностью его использовать, включая убытки из-за потерянного, украденного, скомпрометированного устройства или устройства с root-доступом, забытого пароля приложения, а также кода или экспорта, которыми Вы поделились. Ничто в настоящем Соглашении не исключает и не ограничивает ответственность, которую нельзя исключить или ограничить по закону, включая ответственность за умысел и грубую неосторожность.''',
      false,
    ),
    (
      r'''12. Прекращение''',
      r'''12.1 Вы можете в любое время прекратить использование Приложения, удалив его. При удалении данные, которые Приложение сохранило на Вашем устройстве, стираются.
12.2 Лицензия автоматически прекращается, если Вы нарушите настоящее Соглашение. Разработчик также может прекратить её в случае нарушения.
12.3 Разделы 4, 5, 10, 11 и настоящий раздел сохраняют силу после прекращения.''',
      false,
    ),
    (r'''13. Связь''', r'''WhatsApp: https://wa.me/@MsgRyovx''', false),
    (
      r'''14. Общие положения''',
      r'''14.1 Если какое-либо положение настоящего Соглашения будет признано недействительным, остальные положения сохраняют силу.
14.2 Настоящее Соглашение является полным соглашением между Вами и Разработчиком в отношении Приложения и заменяет предыдущие версии.''',
      false,
    ),
    (r'''Ryovx Authenticator''', r'''''', true),
    (
      r'''Политика конфиденциальности''',
      r'''Версия 1.0. Действует с даты первого выпуска этой версии приложения.''',
      true,
    ),
    (
      r'''1. Ответственное лицо''',
      r'''Приложение разработано и принадлежит Абдуррахман Мухаммад Раби Ахмед (عبدالرحمن محمد ربيع أحمد), основателю и владельцу Ryovx («Разработчик»). Связь: WhatsApp, https://wa.me/@MsgRyovx.''',
      false,
    ),
    (
      r'''2. Кратко''',
      r'''Ryovx Authenticator создаёт одноразовые коды на Вашем устройстве. В нём нет системы учётных записей, собственного сервера, аналитики, рекламы и отслеживания. Ваши учётные записи и секретные ключи хранятся в зашифрованном хранилище на устройстве и покидают его только тогда, когда Вы выбираете экспорт или перенос.''',
      false,
    ),
    (
      r'''3. Какие сведения обрабатывает Приложение''',
      r'''- Добавленные Вами учётные записи: название сервиса, имя учётной записи, секретный ключ, тип и параметры кода, а также созданные Вами теги.
- Ваши настройки: язык, тема, способ блокировки и связанные параметры.
- Ваше принятие текущей версии Соглашения.
- Текст, считанный с QR-кода, который Вы сканируете, или из вставленной Вами ссылки, для добавления или импорта учётной записи.
Всё это хранится на Вашем устройстве. Разработчик этого не получает.''',
      false,
    ),
    (
      r'''4. Разрешения''',
      r'''Приложение запрашивает разрешение на биометрию, чтобы Android мог проверить Ваш отпечаток пальца или лицо при использовании блокировки устройства. Разрешение на камеру запрашивается только тогда, когда Вы решаете отсканировать QR-код; Вы можете отказать и добавить учётные записи вводом или вставкой. Приложение не запрашивает разрешение на доступ в интернет. Приложение не получает Ваши биометрические данные: проверку выполняет Android.''',
      false,
    ),
    (
      r'''5. Сканирование QR-кодов''',
      r'''При сканировании QR-кода Приложение использует камеру внутри Приложения. Кадры камеры считываются в памяти устройства, чтобы найти код. Они не сохраняются и никуда не отправляются. Приложение сохраняет только текст кода, который Вы решили добавить или импортировать.''',
      false,
    ),
    (
      r'''6. Как защищены Ваши данные''',
      r'''6.1 Хранилище зашифровано на устройстве.
6.2 В настройках Вы выбираете способ открытия хранилища: без блокировки, блокировка устройства или пароль приложения.
- Без блокировки: хранилище зашифровано ключом, который хранит Android, но Приложение открывается без запроса. Любой, кто может открыть Приложение на Вашем разблокированном телефоне, увидит Ваши коды.
- Блокировка устройства: для открытия хранилища требуется блокировка экрана Вашего устройства или биометрия.
- Пароль приложения: хранилище шифруется ключом, полученным из Вашего пароля с помощью PBKDF2-HMAC-SHA256 (600 000 итераций) и AES-256-GCM. Пароль должен содержать не менее 10 символов. После повторных неверных попыток задержки увеличиваются. Разработчик не может восстановить пароль, а если Вы его забудете, сохранённые коды восстановить будет невозможно.
6.3 Если блокировка включена и включён параметр «повторная проверка для чувствительных действий», Приложение запросит у Вас проверку ещё раз перед показом ключа, экспортом или удалением. Без блокировки дополнительной проверки нет.
6.4 Приложение скрывает своё содержимое на снимках экрана и в списке недавних приложений и отключает облачное резервное копирование своих данных в Android.
6.5 Абсолютно защищённых программ не бывает. Потеря устройства, получение на нём root-доступа или заражение могут привести к раскрытию Ваших кодов.''',
      false,
    ),
    (
      r'''7. Экспорт и перенос''',
      r'''Когда Вы экспортируете или переносите коды, данные попадают туда, куда Вы их отправляете. Совместимый экспорт использует формат, который читают другие приложения-аутентификаторы, поэтому любой, кто получит QR-код или файл, сможет использовать Ваши коды. Защищённый экспорт Ryovx шифруется парольной фразой, которую выбираете Вы. Разработчик не получает экспорт.''',
      false,
    ),
    (
      r'''8. Передача и раскрытие''',
      r'''Разработчик не собирает, не продаёт, не сдаёт в аренду и не передаёт Ваши персональные данные, поскольку Приложение не отправляет их за пределы устройства. В Приложении нет рекламы и аналитики. Android и производитель Вашего устройства обрабатывают данные в соответствии со своими политиками, когда Вы используете зависящие от них функции, такие как биометрия и камера.''',
      false,
    ),
    (
      r'''9. Связь с Разработчиком''',
      r'''Если Вы свяжетесь с Разработчиком через WhatsApp, WhatsApp и Meta обработают Ваше сообщение в соответствии со своими условиями и политикой конфиденциальности, а Разработчик увидит то, что Вы отправили. Не отправляйте секретные ключи, коды и пароли.''',
      false,
    ),
    (
      r'''10. Хранение и удаление''',
      r'''Данные остаются на Вашем устройстве, пока Вы не удалите учётные записи в Приложении или не удалите само Приложение. При удалении Приложения хранилище и настройки стираются. Файлы экспорта и QR-коды, которые Вы создали, остаются там, где Вы их сохранили или показали, и удалить их нужно Вам самостоятельно.''',
      false,
    ),
    (
      r'''11. Ваши права''',
      r'''Поскольку у Разработчика нет Ваших данных, доступ к ним, их исправление и удаление Вы выполняете сами внутри Приложения. Если у Вас есть вопрос об этой политике или Вы хотите реализовать право, предусмотренное применимым законодательством, свяжитесь с Разработчиком по контактам из раздела 1.''',
      false,
    ),
    (
      r'''12. Изменения политики''',
      r'''Если способ обработки данных Приложением изменится, Разработчик опубликует новую версию, а Приложение предложит Вам принять её, прежде чем Вы продолжите.''',
      false,
    ),
  ],
  'zh': [
    (r'''Ryovx Authenticator''', r'''''', true),
    (r'''最终用户许可协议''', r'''版本 1.0。自本版本应用首次发布之日起生效。''', true),
    (
      r'''1. 当事方与定义''',
      r'''1.1 “开发者”指 阿卜杜勒拉赫曼·穆罕默德·拉比·艾哈迈德 (عبدالرحمن محمد ربيع أحمد),即 Ryovx 的创始人、所有者及本应用的开发者。“Ryovx”是本应用及相关产品的名称和品牌。
1.2 “本应用”指适用于 Android 的 Ryovx Authenticator,包括其代码、设计、标识、文字、翻译及任何更新。
1.3 “您”指安装或使用本应用的个人。
1.4 “个人使用”指个人在自己的设备上为自己的账户使用本应用,包括工作账户。受雇于公司或其他组织的员工或成员自行单独使用本应用的,视为个人使用者。
1.5 “机构使用”指公司或其他组织作为整体或为其人员采用或部署本应用。''',
      false,
    ),
    (
      r'''2. 接受''',
      r'''安装、打开或使用本应用即表示您同意本协议。如不同意,请勿安装或使用本应用。本协议变更时,本应用会在您继续使用之前要求您接受新版本。''',
      false,
    ),
    (
      r'''3. 许可''',
      r'''3.1 开发者授予您有限的、仅限个人使用的、可撤销的、非独占的、不可转让的许可,允许您在您拥有或控制的设备上安装和使用本应用。
3.2 本应用是被许可使用,而不是被出售。所有未明确授予的权利均予保留。
3.3 机构使用不在本协议的许可范围之内。机构使用需要就 Ryovx Enterprise Authenticator 另行签订协议;该产品是独立产品,适用其自身的条款。如需咨询,请使用第 13 条中的联系渠道。''',
      false,
    ),
    (
      r'''4. 限制''',
      r'''除适用法律赋予您且不能通过协议排除的权利外,您不得,也不得允许他人:
(a) 复制、出售、出租、租赁、转许可、分发、发布本应用或以其他方式将其提供给他人;
(b) 反编译、反汇编、逆向工程本应用,或试图提取其源代码、算法、加密设计或资源;
(c) 修改、重新打包、重新签名本应用或创作其衍生作品;
(d) 删除、更改或隐藏任何所有权声明、名称或标识;
(e) 规避、停用或干扰本应用的任何安全、锁定、许可或完整性功能;
(f) 将本应用用于机构使用;
(g) 以暗示您是开发者或获得开发者认可的方式使用 Ryovx 的名称、标识或图标。''',
      false,
    ),
    (
      r'''5. 所有权与知识产权''',
      r'''5.1 本应用及其名称、标识、图标、设计、文字和翻译归开发者所有。版权所有 (c) 2020-2026 Ryovx。保留所有权利。
5.2 您添加到本应用中的账户、密钥及其他数据仍归您所有。本协议不赋予开发者对其的任何所有权。
5.3 其他产品名称,包括 Google Authenticator 和 Google Play,归其各自所有者所有。本应用与它们无关联,也未获得它们的认可。''',
      false,
    ),
    (
      r'''6. 您的责任''',
      r'''6.1 您应对您的设备、其屏幕锁、应用密码,以及您导出的任何文件或二维码的安全负责。
6.2 应用锁定是可选的。如果您选择不使用锁定,任何能在您已解锁的设备上打开本应用的人都可以看到您的验证码。
6.3 如果您设置了应用密码,开发者无法找回。如果您忘记密码,存储在本应用中的验证码将无法恢复。
6.4 请将重要账户的恢复码和备份保存在与本应用分开的地方。
6.5 您只能添加您有权使用的账户,并且必须遵守这些账户所属服务的条款。''',
      false,
    ),
    (
      r'''7. 转移与导出''',
      r'''7.1 本应用可以将您的验证码导出为其他验证器应用能够读取的格式,也可以导出为仅本应用能够读取的受保护格式。导出的时间和去向由您决定。
7.2 以兼容其他应用的格式导出的内容,任何获得它的人都可以使用。请像对待密钥本身一样对待它。
7.3 由于目标格式不支持,部分账户可能在导出时被跳过。本应用会显示被跳过的数量。''',
      false,
    ),
    (
      r'''8. 更新与应用变更''',
      r'''开发者可以随时更新、更改、暂停或终止本应用或其任何功能。更新可能改变本应用的工作方式。更新后继续使用即表示您接受。''',
      false,
    ),
    (
      r'''9. 隐私''',
      r'''您对本应用的使用同样受 Ryovx Authenticator 隐私政策约束,该政策构成本协议的一部分。''',
      false,
    ),
    (
      r'''10. 免责声明''',
      r'''在法律允许的最大范围内,本应用按“现状”和“可用”状态提供。开发者不保证本应用不间断、无错误、能够抵御所有攻击,或能在所有设备上运行。没有任何软件能保证绝对安全。本协议的任何内容均不限制您依法享有且不能排除的任何保证或权利。''',
      false,
    ),
    (
      r'''11. 责任限制''',
      r'''在法律允许的最大范围内,开发者不对因使用或无法使用本应用而产生的间接损失或后果性损失,或账户、验证码、数据访问权限的丧失及利润损失承担责任,包括因设备丢失、被盗、被入侵或已获取 root 权限、忘记应用密码,或您共享的验证码或导出内容所造成的损失。本协议的任何内容均不排除或限制依法不能排除或限制的责任,包括因故意或重大过失产生的责任。''',
      false,
    ),
    (
      r'''12. 终止''',
      r'''12.1 您可以随时通过卸载本应用来停止使用。卸载会删除本应用存储在您设备上的数据。
12.2 如果您违反本协议,许可将自动终止。开发者也可因违约而终止许可。
12.3 第 4、5、10、11 条及本条在终止后继续有效。''',
      false,
    ),
    (r'''13. 联系方式''', r'''WhatsApp:https://wa.me/@MsgRyovx''', false),
    (
      r'''14. 一般条款''',
      r'''14.1 如果本协议的任何条款被认定为无效,其余条款仍然有效。
14.2 本协议构成您与开发者之间关于本应用的完整协议,并取代此前的版本。''',
      false,
    ),
    (r'''Ryovx Authenticator''', r'''''', true),
    (r'''隐私政策''', r'''版本 1.0。自本版本应用首次发布之日起生效。''', true),
    (
      r'''1. 责任方''',
      r'''本应用由 Ryovx 的创始人和所有者 阿卜杜勒拉赫曼·穆罕默德·拉比·艾哈迈德 (عبدالرحمن محمد ربيع أحمد)(“开发者”)开发并拥有。联系方式:WhatsApp,https://wa.me/@MsgRyovx。''',
      false,
    ),
    (
      r'''2. 概述''',
      r'''Ryovx Authenticator 在您的设备上生成一次性验证码。它没有账户系统,没有自己的服务器,也没有分析、广告或跟踪。您的账户和密钥保存在设备上的加密保险库中,只有在您选择导出或转移时才会离开设备。''',
      false,
    ),
    (
      r'''3. 应用处理的信息''',
      r'''- 您添加的账户:服务名称、账户名称、密钥、验证码类型和设置,以及您创建的标签。
- 您的设置:语言、主题、锁定方式及相关选项。
- 您对当前协议版本的接受记录。
- 您扫描的二维码或粘贴的链接中读取的文本,用于添加或导入账户。
所有这些内容都存储在您的设备上。开发者不会收到。''',
      false,
    ),
    (
      r'''4. 权限''',
      r'''本应用请求生物识别权限,以便在您使用设备锁时由 Android 验证您的指纹或面容。只有当您选择扫描二维码时,本应用才会请求相机权限;您可以拒绝,并通过输入或粘贴的方式添加账户。本应用不请求互联网权限。本应用不会收到您的生物识别数据,验证由 Android 完成。''',
      false,
    ),
    (
      r'''5. 二维码扫描''',
      r'''扫描二维码时,本应用使用应用内的相机。相机画面帧在设备内存中被读取以找到二维码,不会被保存,也不会发送到任何地方。本应用只保留您选择添加或导入的二维码文本。''',
      false,
    ),
    (
      r'''6. 您的数据如何受到保护''',
      r'''6.1 保险库在设备上加密。
6.2 您在设置中选择保险库的打开方式:不锁定、设备锁,或应用密码。
- 不锁定:保险库使用由 Android 保管的密钥加密,但本应用打开时不要求验证。任何能在您已解锁的手机上打开本应用的人都可以看到您的验证码。
- 设备锁:打开保险库需要您的设备屏幕锁或生物识别。
- 应用密码:保险库使用由您的密码派生的密钥加密,采用 PBKDF2-HMAC-SHA256(600,000 次迭代)和 AES-256-GCM。密码至少 10 个字符。多次输错后,等待时间会逐步增加。开发者无法找回密码;如果您忘记密码,存储的验证码将无法恢复。
6.3 如果已启用锁定,并且启用了“敏感操作再次验证”,本应用会在显示密钥、导出或删除之前再次要求您验证。不锁定时没有额外验证。
6.4 本应用会在截图和最近任务视图中隐藏其内容,并关闭 Android 对其数据的云备份。
6.5 没有绝对安全的软件。设备丢失、被获取 root 权限或被感染,可能导致您的验证码泄露。''',
      false,
    ),
    (
      r'''7. 导出与转移''',
      r'''当您导出或转移验证码时,数据会去往您发送的地方。兼容格式的导出使用其他验证器应用可以读取的格式,因此任何获取该二维码或文件的人都可以使用您的验证码。Ryovx 受保护的导出使用您选择的口令加密。开发者不会收到导出内容。''',
      false,
    ),
    (
      r'''8. 共享与披露''',
      r'''由于本应用不会将数据发送到设备之外,开发者不收集、出售、出租或共享您的个人数据。本应用不含广告或分析。当您使用依赖 Android 和设备制造商的功能(例如生物识别和相机)时,它们会按照各自的政策处理数据。''',
      false,
    ),
    (
      r'''9. 联系开发者''',
      r'''如果您通过 WhatsApp 联系开发者,WhatsApp 和 Meta 会按照各自的条款和隐私政策处理您的消息,开发者将看到您发送的内容。请勿发送密钥、验证码或密码。''',
      false,
    ),
    (
      r'''10. 保留与删除''',
      r'''数据会保留在您的设备上,直到您在本应用中删除账户或卸载本应用。卸载会删除保险库和设置。您创建的导出文件和二维码会保留在您保存或展示的地方,需要您自行删除。''',
      false,
    ),
    (
      r'''11. 您的权利''',
      r'''由于开发者不持有您的任何数据,查阅、更正和删除均由您在本应用内完成。如果您对本政策有疑问,或希望行使适用法律规定的权利,请通过第 1 条的联系方式联系开发者。''',
      false,
    ),
    (
      r'''12. 本政策的变更''',
      r'''如果本应用处理数据的方式发生变化,开发者将发布新版本,本应用会在您继续使用之前要求您接受。''',
      false,
    ),
  ],
};
