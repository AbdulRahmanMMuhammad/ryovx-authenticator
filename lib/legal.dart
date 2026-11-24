import 'package:flutter/material.dart';

import 'glass.dart';
import 'vm.dart';

const legalVersion = 'terms-v1';

const _en = <(String, String)>[
  ('Privacy Policy', 'Draft.'),
  (
    'What the app handles',
    'Service names, account names, secret keys and tags you add, plus your language, theme and security settings. All of it stays on your device. There is no account, no server and no sync.',
  ),
  (
    'Protection',
    'Your codes are kept in an encrypted vault. Locking the app is optional. In Settings you choose no lock, your device screen lock, or an app password. With no lock the vault is still encrypted with a key held by Android, but the app opens without a prompt, so anyone who opens the app on your unlocked phone can see your codes. An app password uses PBKDF2-HMAC-SHA256 with 600,000 iterations and AES-256-GCM, needs at least 10 characters, and adds delays after 5 failed attempts. We cannot recover a forgotten app password, and the stored codes become unrecoverable. A lost, rooted or infected device may still expose your codes.',
  ),
  (
    'Sharing',
    'We do not collect, sell or share your data. The app has no analytics, ads or crash reporting.',
  ),
  (
    'QR scanning',
    'Scanning uses the Google code scanner from Google Play services. The app itself asks for no camera and no internet permission. Google Play services handles the camera, may download its scanning component, and follows Google\'s own terms and privacy policy. The scanned text is returned to the app to add or import an account.',
  ),
  (
    'Biometrics',
    'Fingerprint and face checks are done by Android. The app never receives biometric data.',
  ),
  (
    'Transfers and exports',
    'You choose where exported codes go. Export to another authenticator creates QR codes in the Google Authenticator migration format. Anyone who sees or captures those QR codes can use your codes. Accounts such as Steam, or with a non-standard period or digits, are skipped and counted. Ryovx protected transfer creates an encrypted file protected by a passphrase you choose. Your data leaves the device only when you start an export or transfer.',
  ),
  (
    'Deleting data',
    'Remove accounts inside the app, or uninstall the app to remove its local data.',
  ),
  ('Terms of Use', 'Draft. Not legal advice.'),
  (
    'License',
    'You get a personal, non-exclusive, non-transferable license to use the app. The app is closed source. © 2020–2026 Ryovx. Published under the Ryovx brand by عبدالرحمن محمد ربيع أحمد.',
  ),
  (
    'Your responsibility',
    'You are responsible for your device, your app password, and the recovery codes of your important accounts. Do not use the app as the only copy of codes you cannot lose.',
  ),
  (
    'Test versions',
    'Test builds can contain bugs and may stop working. Do not use them for accounts you cannot recover.',
  ),
  (
    'No warranty',
    'The app is provided as is, without warranty, to the extent the law allows. We are not liable for lost access, lost codes or indirect damages, to the extent the law allows.',
  ),
  (
    'Other names',
    'Google Authenticator and other product names belong to their owners. Ryovx is not affiliated with them.',
  ),
  (
    'Contact',
    'WhatsApp: https://wa.me/@MsgRyovx. More ways to contact will be added.',
  ),
];

const _ar = <(String, String)>[
  ('سياسة الخصوصية', 'مسودة.'),
  (
    'ما يتعامل معه التطبيق',
    'أسماء الخدمات وأسماء الحسابات والمفاتيح السرية والوسوم التي تضيفها، مع إعدادات اللغة والمظهر والأمان. كل ذلك يبقى على جهازك. لا يوجد حساب ولا خادم ولا مزامنة.',
  ),
  (
    'الحماية',
    'تُحفظ أكوادك في خزنة مشفّرة. قفل التطبيق اختياري. تختار من الإعدادات بين بدون قفل أو قفل شاشة الجهاز أو كلمة مرور للتطبيق. بدون قفل تبقى الخزنة مشفّرة بمفتاح يحفظه أندرويد، لكن التطبيق يفتح دون طلب، فيستطيع أي شخص يفتح التطبيق على هاتفك المفتوح رؤية أكوادك. كلمة مرور التطبيق تستخدم PBKDF2-HMAC-SHA256 بعدد 600000 تكرار مع AES-256-GCM، وتتطلب 10 أحرف على الأقل، وتُضاف مهلة بعد 5 محاولات فاشلة. لا يمكننا استرجاع كلمة مرور منسية، وتصبح الأكواد المخزنة غير قابلة للاسترجاع. وقد يكشف جهاز مفقود أو مخترق أكوادك رغم ذلك.',
  ),
  (
    'المشاركة',
    'لا نجمع بياناتك ولا نبيعها ولا نشاركها. لا يحتوي التطبيق على تحليلات أو إعلانات أو تقارير أعطال.',
  ),
  (
    'مسح QR',
    'يستخدم المسح ماسح الأكواد من Google Play services. التطبيق نفسه لا يطلب إذن الكاميرا ولا الإنترنت. تتولى خدمات Google Play الكاميرا وقد تنزّل مكوّن المسح، وتخضع لشروط Google وسياسة خصوصيتها. يُعاد النص الممسوح إلى التطبيق لإضافة حساب أو استيراده.',
  ),
  (
    'القياسات الحيوية',
    'فحص البصمة أو الوجه يتم بواسطة أندرويد. لا يستلم التطبيق أي بيانات حيوية.',
  ),
  (
    'النقل والتصدير',
    'أنت تختار وجهة الأكواد المصدَّرة. التصدير لمصادِق آخر ينشئ رموز QR بصيغة نقل Google Authenticator. أي شخص يرى هذه الرموز أو يلتقطها يستطيع استخدام أكوادك. تُتخطى الحسابات مثل Steam أو ذات الفترة أو عدد الأرقام غير القياسي ويُعرض عددها. النقل المحمي من Ryovx ينشئ ملفًا مشفّرًا بعبارة مرور تختارها. لا تغادر بياناتك الجهاز إلا عندما تبدأ تصديرًا أو نقلًا.',
  ),
  (
    'حذف البيانات',
    'احذف الحسابات من داخل التطبيق أو أزل التطبيق لحذف بياناته المحلية.',
  ),
  ('شروط الاستخدام', 'مسودة. ليست استشارة قانونية.'),
  (
    'الترخيص',
    'تحصل على ترخيص شخصي غير حصري وغير قابل للتحويل لاستخدام التطبيق. التطبيق مغلق المصدر. © 2020–2026 Ryovx. يُنشر تحت علامة Ryovx بواسطة عبدالرحمن محمد ربيع أحمد.',
  ),
  (
    'مسؤوليتك',
    'أنت مسؤول عن جهازك وكلمة مرور التطبيق وأكواد الاسترداد لحساباتك المهمة. لا تجعل التطبيق النسخة الوحيدة من أكواد لا تحتمل فقدها.',
  ),
  (
    'النسخ التجريبية',
    'قد تحتوي النسخ التجريبية على أخطاء وقد تتوقف عن العمل. لا تستخدمها لحسابات لا يمكنك استردادها.',
  ),
  (
    'بدون ضمان',
    'يُقدَّم التطبيق كما هو دون ضمان بالقدر الذي يسمح به القانون. ولا نتحمل المسؤولية عن فقدان الوصول أو الأكواد أو الأضرار غير المباشرة بالقدر الذي يسمح به القانون.',
  ),
  (
    'أسماء أخرى',
    'Google Authenticator وأسماء المنتجات الأخرى ملك لأصحابها. Ryovx غير تابع لها.',
  ),
  ('التواصل', 'واتساب: https://wa.me/@MsgRyovx. ستُضاف طرق تواصل أخرى لاحقًا.'),
];

const _ja = <(String, String)>[
  ('プライバシーポリシー', 'ドラフトです。'),
  (
    'アプリが扱う情報',
    '追加したサービス名、アカウント名、秘密鍵、タグと、言語・テーマ・セキュリティ設定です。すべて端末内に保存されます。アカウント、サーバー、同期はありません。',
  ),
  (
    '保護',
    'コードは暗号化された保管庫に保存されます。アプリのロックは任意で、設定でロックなし、端末の画面ロック、アプリのパスワードから選べます。ロックなしでも保管庫はAndroidが保持する鍵で暗号化されますが、アプリは確認なしで開くため、ロック解除済みの端末でアプリを開けば誰でもコードを見られます。アプリのパスワードはPBKDF2-HMAC-SHA256(60万回)とAES-256-GCMを使い、10文字以上が必要で、5回失敗すると待ち時間が入ります。忘れたパスワードは復元できず、保存したコードは回復できなくなります。紛失・root化・感染した端末ではコードが漏れる可能性があります。',
  ),
  ('共有', 'データの収集、販売、共有は行いません。分析、広告、クラッシュレポートはありません。'),
  (
    'QRスキャン',
    'スキャンにはGoogle Play servicesのコードスキャナーを使います。アプリ自体はカメラ権限もインターネット権限も要求しません。Google Play servicesがカメラを扱い、スキャン用コンポーネントをダウンロードすることがあり、Googleの規約とプライバシーポリシーに従います。読み取ったテキストはアカウントの追加や取り込みのためにアプリへ返されます。',
  ),
  ('生体認証', '指紋や顔の確認はAndroidが行います。アプリが生体データを受け取ることはありません。'),
  (
    '移行とエクスポート',
    'エクスポート先はあなたが選びます。他の認証アプリへのエクスポートはGoogle Authenticator形式の移行QRコードを作成します。そのQRコードを見たり撮影したりした人はコードを使えます。Steamや、周期・桁数が標準でないアカウントはスキップされ、件数が表示されます。Ryovx保護転送は、あなたが決めたパスフレーズで保護された暗号化ファイルを作成します。データが端末の外に出るのは、あなたがエクスポートや移行を始めたときだけです。',
  ),
  ('データの削除', 'アプリ内でアカウントを削除するか、アプリをアンインストールするとローカルデータが削除されます。'),
  ('利用規約', 'ドラフトです。法的助言ではありません。'),
  (
    'ライセンス',
    'アプリを使うための、個人的、非独占的、譲渡不可のライセンスを付与します。アプリはクローズドソースです。© 2020–2026 Ryovx。Ryovxブランドとして عبدالرحمن محمد ربيع أحمد が公開しています。',
  ),
  (
    'あなたの責任',
    '端末、アプリのパスワード、重要なアカウントのリカバリーコードはあなたの責任です。失えないコードの唯一の控えとしてアプリを使わないでください。',
  ),
  ('テスト版', 'テスト版には不具合があり、動作しなくなることがあります。復旧できないアカウントには使わないでください。'),
  (
    '無保証',
    '本アプリは現状のまま、法律で認められる範囲で無保証で提供されます。アクセスやコードの喪失、間接的な損害について、法律で認められる範囲で責任を負いません。',
  ),
  ('他の名称', 'Google Authenticatorなどの製品名は各所有者のものです。Ryovxはそれらと提携していません。'),
  ('連絡先', 'WhatsApp: https://wa.me/@MsgRyovx。今後ほかの連絡方法も追加されます。'),
];

List<(String, String)> legalText(String code) => code == 'ar'
    ? _ar
    : code == 'ja'
    ? _ja
    : _en;

List<Widget> legalBody(BuildContext context, Vm vm) {
  final t = legalText(vm.code);
  final out = <Widget>[];
  for (var i = 0; i < t.length; i++) {
    final head = i == 0 || i == 8;
    out.add(
      Padding(
        padding: EdgeInsets.only(top: head ? 18 : 10, bottom: 4),
        child: Text(
          t[i].$1,
          style: TextStyle(
            fontSize: head ? 22 : 16,
            fontWeight: head ? FontWeight.w800 : FontWeight.w700,
            color: head ? accentFg : null,
          ),
        ),
      ),
    );
    out.add(
      Text(
        t[i].$2,
        style: TextStyle(
          fontSize: 14.5,
          height: 1.4,
          color: Theme.of(context).hintColor,
        ),
      ),
    );
  }
  return out;
}

class LegalPage extends StatelessWidget {
  final Vm vm;
  const LegalPage({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    final l = vm.l;
    return GPage(
      title: l.t('legal_title'),
      backLabel: l.t('back'),
      children: [
        Glass(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: legalBody(context, vm),
          ),
        ),
      ],
    );
  }
}

class ConsentGate extends StatefulWidget {
  final Vm vm;
  const ConsentGate({super.key, required this.vm});

  @override
  State<ConsentGate> createState() => _ConsentGateState();
}

class _ConsentGateState extends State<ConsentGate> {
  bool agreed = false;

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    final l = vm.l;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Backdrop(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(
                  l.t('ob_legal_title'),
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: Glass(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: legalBody(context, vm),
                      ),
                    ),
                  ),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: agreed,
                  activeColor: accent,
                  title: Text(l.t('ob_agree')),
                  onChanged: (v) => setState(() => agreed = v == true),
                ),
                GButton(
                  l.t('cont'),
                  agreed ? () => vm.setPref('consent', legalVersion) : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
