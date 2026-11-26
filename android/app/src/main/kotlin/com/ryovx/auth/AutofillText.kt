package com.ryovx.auth

import java.util.Locale

object AutofillText {
    private val t = mapOf(
        "en" to listOf("Ryovx Authenticator: unlock to fill code", "Choose an account to fill", "Suggested", "Other accounts", "Password", "Unlock", "Cancel", "Wrong password", "No accounts that can be filled", "Too many attempts", "Cannot unlock", "Fill into:", "Locked. Try again in {n} s"),
        "ar" to listOf("Ryovx Authenticator: افتح القفل لملء الرمز", "اختر حسابًا للملء", "مقترح", "حسابات أخرى", "كلمة المرور", "فتح", "إلغاء", "كلمة مرور خاطئة", "لا توجد حسابات يمكن ملؤها", "محاولات كثيرة", "تعذر الفتح", "الملء في:", "مقفل. حاول بعد {n} ث"),
        "ja" to listOf("Ryovx Authenticator：ロック解除してコードを入力", "入力するアカウントを選択", "候補", "その他のアカウント", "パスワード", "解除", "キャンセル", "パスワードが違います", "入力できるアカウントがありません", "試行回数が多すぎます", "解除できません", "入力先：", "ロック中。{n}秒後に再試行"),
        "zh" to listOf("Ryovx Authenticator：解锁以填入验证码", "选择要填入的账户", "推荐", "其他账户", "密码", "解锁", "取消", "密码错误", "没有可填入的账户", "尝试次数过多", "无法解锁", "填入到：", "已锁定。请 {n} 秒后重试"),
        "ru" to listOf("Ryovx Authenticator: разблокируйте, чтобы ввести код", "Выберите аккаунт для ввода", "Рекомендуемые", "Другие аккаунты", "Пароль", "Разблокировать", "Отмена", "Неверный пароль", "Нет аккаунтов для ввода", "Слишком много попыток", "Не удалось разблокировать", "Ввод в:", "Заблокировано. Повторите через {n} с"),
    )

    fun pick(pref: String?): String {
        val c = if (pref == null || pref == "system") Locale.getDefault().language else pref
        return if (c in t) c else "en"
    }

    fun get(pref: String?, i: Int): String = t.getValue(pick(pref))[i]
    const val PROMPT = 0; const val CHOOSE = 1; const val SUGGESTED = 2; const val OTHER = 3
    const val PASSWORD = 4; const val UNLOCK = 5; const val CANCEL = 6; const val WRONG = 7
    const val NONE = 8; const val MANY = 9; const val FAIL = 10; const val INTO = 11; const val LOCKED = 12
}
