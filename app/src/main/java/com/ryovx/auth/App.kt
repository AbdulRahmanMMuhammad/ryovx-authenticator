package com.ryovx.auth

import android.app.LocaleManager
import android.content.ClipData
import android.content.ClipboardManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.LocaleList
import android.os.PersistableBundle
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

private fun groupCode(c: String): String {
    val h = c.length / 2 + c.length % 2
    return c.substring(0, h) + " " + c.substring(h)
}

@Composable
fun RyovxApp(s: AppState, act: MainActivity) {
    val msg = s.message
    LaunchedEffect(msg) { if (msg != null) { delay(2500); s.message = null } }

    Column(Modifier.fillMaxSize().safeDrawingPadding().padding(horizontal = 20.dp)) {
        Box(Modifier.weight(1f)) {
            if (!s.secure) NoLockScreen(s) else if (s.locked) LockScreen(s) else when (val sc = s.screen) {
                is Screen.List -> ListScreen(s)
                is Screen.Add -> AddScreen(s)
                is Screen.Detail -> DetailScreen(s, sc.id)
                is Screen.Settings -> SettingsScreen(s)
                is Screen.Export -> ExportScreen(s)
                is Screen.ImportPw -> ImportScreen(s)
            }
        }
        if (msg != null) {
            T(msg, Modifier.fillMaxWidth().padding(bottom = 12.dp).clip(RoundedCornerShape(14.dp)).background(pal.surface).padding(14.dp)
                .semantics { liveRegion = LiveRegionMode.Polite }, align = TextAlign.Center)
        }
    }
}

@Composable
fun LockScreen(s: AppState) {
    val title = stringResource(R.string.unlock_prompt)
    fun go() = s.gate.prompt(title, strong = false) { ok -> if (ok && !s.openVault()) s.message = s.errSave }
    LaunchedEffect(s.locked) { if (s.locked) { delay(350); go() } }
    Column(Modifier.fillMaxSize(), verticalArrangement = Arrangement.Center, horizontalAlignment = Alignment.CenterHorizontally) {
        T(stringResource(R.string.app_name), size = 14.sp, color = pal.accent, weight = FontWeight.SemiBold)
        Spacer(Modifier.height(12.dp))
        T(stringResource(R.string.lock_title), size = 30.sp, weight = FontWeight.Bold, heading = true)
        Spacer(Modifier.height(8.dp))
        T(stringResource(R.string.lock_body), color = pal.muted, align = TextAlign.Center)
        Spacer(Modifier.height(28.dp))
        Btn(stringResource(R.string.unlock), { go() }, Modifier.fillMaxWidth())
    }
}

@Composable
fun NoLockScreen(s: AppState) {
    Column(Modifier.fillMaxSize(), verticalArrangement = Arrangement.Center, horizontalAlignment = Alignment.CenterHorizontally) {
        T(stringResource(R.string.app_name), size = 14.sp, color = pal.accent, weight = FontWeight.SemiBold)
        Spacer(Modifier.height(12.dp))
        T(stringResource(R.string.lock_title), size = 30.sp, weight = FontWeight.Bold, heading = true)
        Spacer(Modifier.height(8.dp))
        T(stringResource(R.string.no_lock), color = pal.muted, align = TextAlign.Center)
        Spacer(Modifier.height(28.dp))
        Btn(stringResource(R.string.retry), { s.secure = s.gate.secure() }, Modifier.fillMaxWidth())
    }
}

@Composable
fun ListScreen(s: AppState) {
    var now by remember { mutableLongStateOf(System.currentTimeMillis()) }
    LaunchedEffect(Unit) { while (true) { now = System.currentTimeMillis(); delay(250 - now % 250) } }
    val copied = stringResource(R.string.copied)
    Column(Modifier.fillMaxSize()) {
        Row(Modifier.fillMaxWidth().padding(vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
            T(stringResource(R.string.app_name), size = 22.sp, weight = FontWeight.Bold, heading = true, modifier = Modifier.weight(1f))
            IconBox("⚙", stringResource(R.string.settings)) { s.screen = Screen.Settings }
        }
        if (s.vaultError) T(stringResource(R.string.err_vault), color = pal.danger, modifier = Modifier.padding(vertical = 8.dp))
        if (s.vaultError) {
            Column(Modifier.weight(1f).fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Btn(stringResource(R.string.retry), { s.openVault() }, Modifier.fillMaxWidth(), primary = false)
                if (!s.confirmReset) Btn(stringResource(R.string.reset_vault), { s.confirmReset = true }, Modifier.fillMaxWidth(), primary = false)
                else {
                    T(stringResource(R.string.reset_confirm_body), color = pal.danger)
                    Btn(stringResource(R.string.reset_confirm), { s.resetVault() }, Modifier.fillMaxWidth())
                    Btn(stringResource(R.string.cancel), { s.confirmReset = false }, Modifier.fillMaxWidth(), primary = false)
                }
            }
        } else if (s.accounts.isEmpty()) {
            Column(Modifier.weight(1f).fillMaxWidth(), verticalArrangement = Arrangement.Center, horizontalAlignment = Alignment.CenterHorizontally) {
                T(stringResource(R.string.empty_title), size = 22.sp, weight = FontWeight.Bold, align = TextAlign.Center)
                Spacer(Modifier.height(8.dp))
                T(stringResource(R.string.empty_body), color = pal.muted, align = TextAlign.Center)
            }
        } else {
            T(stringResource(R.string.tap_to_copy), size = 13.sp, color = pal.muted, modifier = Modifier.padding(bottom = 8.dp))
            LazyColumn(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                items(s.accounts, key = { it.id }) { a -> AccountCard(a, now, s, copied) }
            }
        }
        Spacer(Modifier.height(12.dp))
        if (!s.vaultError) Btn(stringResource(R.string.add), { s.screen = Screen.Add }, Modifier.fillMaxWidth().padding(bottom = 12.dp))
    }
}

@Composable
fun IconBox(glyph: String, label: String, onClick: () -> Unit) {
    Box(
        Modifier.size(48.dp).clip(RoundedCornerShape(24.dp)).clickable(role = Role.Button, onClickLabel = label, onClick = onClick)
            .semantics { contentDescription = label },
        contentAlignment = Alignment.Center,
    ) { T(glyph, size = 22.sp, color = pal.muted) }
}

@Composable
fun AccountCard(a: Account, now: Long, s: AppState, copiedMsg: String) {
    val ctx = LocalContext.current
    val p = pal
    val code = Totp.code(a.secret, a.algo, a.digits, a.period, now)
    val left = Totp.secondsLeft(a.period, now)
    val frac = Totp.fractionLeft(a.period, now)
    val low = left <= 5
    val spoken = code.toCharArray().joinToString(" ")
    val leftText = stringResource(R.string.seconds_left, left)
    Row(
        Modifier.fillMaxWidth().clip(RoundedCornerShape(20.dp)).background(p.surface)
            .clickable(role = Role.Button) {
                val cm = ctx.getSystemService(ClipboardManager::class.java)
                val clip = ClipData.newPlainText("code", code)
                clip.description.extras = PersistableBundle().apply { putBoolean("android.content.extra.IS_SENSITIVE", true) }
                cm.setPrimaryClip(clip)
                val ourTs = try { cm.primaryClipDescription?.timestamp ?: -1L } catch (e: Exception) { -1L }
                s.message = copiedMsg
                Handler(Looper.getMainLooper()).postDelayed({
                    try {
                        val d = cm.primaryClipDescription
                        val cur = cm.primaryClip
                        // clear only if the clipboard still holds this exact copy (same timestamp and same text)
                        if (ourTs > 0 && d != null && d.timestamp == ourTs && cur != null && cur.itemCount > 0 && cur.getItemAt(0).text?.toString() == code) cm.clearPrimaryClip()
                    } catch (e: Exception) {}
                }, 30_000)
            }
            .semantics(mergeDescendants = true) { contentDescription = "${a.title}. ${a.subtitle}. $spoken"; stateDescription = leftText }
            .padding(start = 18.dp, top = 14.dp, bottom = 14.dp, end = 6.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(Modifier.weight(1f)) {
            T(a.title, weight = FontWeight.SemiBold, size = 16.sp)
            if (a.subtitle.isNotBlank()) T(a.subtitle, size = 13.sp, color = p.muted)
            Spacer(Modifier.height(6.dp))
            CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                T(groupCode(code), size = 34.sp, mono = true, weight = FontWeight.Bold, color = if (low) p.danger else p.accent,
                    modifier = Modifier.clearAndSetSemantics { })
            }
        }
        val ring = p.line; val fill = if (low) p.danger else p.accent
        Box(Modifier.size(40.dp).clearAndSetSemantics { }, contentAlignment = Alignment.Center) {
            Canvas(Modifier.fillMaxSize()) {
                val st = Stroke(width = 4.dp.toPx(), cap = StrokeCap.Round)
                val inset = 2.dp.toPx()
                val sz = Size(size.width - 2 * inset, size.height - 2 * inset)
                drawArc(ring, 0f, 360f, false, Offset(inset, inset), sz, style = st)
                drawArc(fill, -90f, 360f * frac, false, Offset(inset, inset), sz, style = st)
            }
            T(left.toString(), size = 12.sp, color = p.muted, mono = true)
        }
        IconBox("⋯", stringResource(R.string.open_details, a.title)) { s.screen = Screen.Detail(a.id) }
    }
}

@Composable
fun AddScreen(s: AppState) {
    BackHandler { s.screen = Screen.List }
    var uri by remember { mutableStateOf("") }
    var issuer by remember { mutableStateOf("") }
    var name by remember { mutableStateOf("") }
    var secret by remember { mutableStateOf("") }
    var adv by remember { mutableStateOf(false) }
    var digits by remember { mutableIntStateOf(6) }
    var period by remember { mutableStateOf("30") }
    var algo by remember { mutableStateOf(Algo.SHA1) }
    var err by remember { mutableStateOf<Int?>(null) }
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(14.dp)) {
        TopBar(stringResource(R.string.add_title), stringResource(R.string.back)) { s.screen = Screen.List }
        Field(stringResource(R.string.paste_uri), uri, { uri = it }, mono = true, singleLine = false, sensitive = true)
        Btn(stringResource(R.string.fill_from_link), {
            val a = OtpUri.parse(uri)
            if (a == null) err = R.string.err_uri else {
                issuer = a.issuer; name = a.name; secret = Base32.encode(a.secret)
                digits = a.digits; period = a.period.toString(); algo = a.algo; err = null
            }
        }, Modifier.fillMaxWidth(), primary = false, enabled = uri.isNotBlank())
        Field(stringResource(R.string.issuer), issuer, { issuer = it })
        Field(stringResource(R.string.account_name), name, { name = it }, keyboard = KeyboardType.Email)
        Field(stringResource(R.string.secret_key), secret, { secret = it }, mono = true, sensitive = true)
        Btn(stringResource(R.string.advanced), { adv = !adv }, Modifier.fillMaxWidth().semantics { stateDescription = if (adv) "▲" else "▼" }, primary = false)
        if (adv) {
            T(stringResource(R.string.digits), size = 13.sp, color = pal.muted)
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                for (d in 6..8) Btn(d.toString(), { digits = d }, Modifier.weight(1f).semantics { selected = digits == d }, primary = digits == d)
            }
            Field(stringResource(R.string.period), period, { period = it.filter(Char::isDigit).take(3) }, keyboard = KeyboardType.Number)
            T(stringResource(R.string.algorithm), size = 13.sp, color = pal.muted)
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                for (a in Algo.values()) Btn(a.name, { algo = a }, Modifier.weight(1f).semantics { selected = algo == a }, primary = algo == a)
            }
        }
        err?.let { T(stringResource(it), color = pal.danger, modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite }) }
        Btn(stringResource(R.string.save), {
            val sec = Base32.decode(secret)
            val per = period.toIntOrNull() ?: 0
            when {
                issuer.isBlank() && name.isBlank() -> err = R.string.err_name
                sec == null -> err = R.string.err_secret
                per !in 10..120 -> err = R.string.err_period
                else -> {
                    val acc = Account(issuer = issuer.trim(), name = name.trim(), secret = sec, algo = algo, digits = digits, period = per)
                    s.save(s.accounts + acc) { s.screen = Screen.List }
                }
            }
        }, Modifier.fillMaxWidth().padding(bottom = 12.dp))
    }
}

@Composable
fun DetailScreen(s: AppState, id: String) {
    BackHandler { s.screen = Screen.List }
    val a = s.accounts.firstOrNull { it.id == id }
    if (a == null) { s.screen = Screen.List; return }
    var confirmDelete by remember { mutableStateOf(false) }
    val revealed = s.revealedId == id
    val title = stringResource(R.string.reveal_prompt)
    val noLock = stringResource(R.string.no_lock)
    LaunchedEffect(revealed) { if (revealed) { delay(30_000); s.revealedId = null } }
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(14.dp)) {
        TopBar(stringResource(R.string.detail_title), stringResource(R.string.back)) { s.screen = Screen.List }
        T(a.title, size = 22.sp, weight = FontWeight.Bold)
        if (a.subtitle.isNotBlank()) T(a.subtitle, color = pal.muted)
        T("${a.algo.name} · ${a.digits} · ${a.period}s", size = 13.sp, color = pal.muted, mono = true)
        if (revealed) {
            T(stringResource(R.string.key_warning), color = pal.danger)
            CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(pal.surface).padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    T(Base32.encode(a.secret).chunked(4).joinToString(" "), size = 22.sp, mono = true, weight = FontWeight.Bold, color = pal.accent)
                    T(a.toUri(), size = 12.sp, mono = true, color = pal.muted)
                }
            }
            Btn(stringResource(R.string.hide_key), { s.revealedId = null }, Modifier.fillMaxWidth(), primary = false)
        } else {
            Btn(stringResource(R.string.show_key), {
                if (!s.gate.secure()) s.message = noLock
                else s.gate.prompt(title, strong = true) { ok -> if (ok) s.revealedId = id }
            }, Modifier.fillMaxWidth())
        }
        if (!confirmDelete) Btn(stringResource(R.string.delete), { confirmDelete = true }, Modifier.fillMaxWidth(), primary = false, danger = true)
        else {
            T(stringResource(R.string.delete_confirm), color = pal.danger)
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Btn(stringResource(R.string.cancel), { confirmDelete = false }, Modifier.weight(1f), primary = false)
                Btn(stringResource(R.string.delete_yes), { s.save(s.accounts.filter { it.id != id }) { s.revealedId = null; s.screen = Screen.List } }, Modifier.weight(1f), danger = true)
            }
        }
    }
}

@Composable
fun SettingsScreen(s: AppState) {
    BackHandler { s.screen = Screen.List }
    val ctx = LocalContext.current
    val exportTitle = stringResource(R.string.export_prompt)
    val noLock = stringResource(R.string.no_lock)
    val tooBig = stringResource(R.string.import_fail)
    val tooLarge = stringResource(R.string.import_too_big)
    val pick = rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()) { uri ->
        run {
            if (uri == null) return@run
            val max = 2_000_000
            val bytes = try { ctx.contentResolver.openInputStream(uri)?.use { it.readNBytes(max + 1) } } catch (e: Exception) { null }
            if (bytes == null || bytes.isEmpty()) s.message = tooBig
            else if (bytes.size > max) s.message = tooLarge
            else { s.pendingImport = bytes; s.screen = Screen.ImportPw }
        }
    }
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(14.dp)) {
        TopBar(stringResource(R.string.settings), stringResource(R.string.back)) { s.screen = Screen.List }
        T(stringResource(R.string.language), size = 13.sp, color = pal.muted)
        if (Build.VERSION.SDK_INT >= 33) {
            val lm = ctx.getSystemService(LocaleManager::class.java)
            val cur = lm.applicationLocales.let { if (it.isEmpty) "" else it[0].language }
            fun set(tag: String) { lm.applicationLocales = if (tag.isEmpty()) LocaleList.getEmptyLocaleList() else LocaleList.forLanguageTags(tag) }
            val opts = listOf("" to stringResource(R.string.lang_system), "en" to "English", "ar" to "العربية", "ja" to "日本語")
            for ((tag, label) in opts) Btn(label, { set(tag) }, Modifier.fillMaxWidth().semantics { selected = cur == tag }, primary = cur == tag)
        } else T(stringResource(R.string.lang_old), color = pal.muted)
        Spacer(Modifier.height(6.dp))
        Btn(stringResource(R.string.export_enc), {
            if (!s.gate.secure()) s.message = noLock
            else s.gate.prompt(exportTitle, strong = true) { ok -> if (ok) s.screen = Screen.Export }
        }, Modifier.fillMaxWidth(), enabled = s.accounts.isNotEmpty())
        Btn(stringResource(R.string.import_backup), { pick.launch(arrayOf("*/*")) }, Modifier.fillMaxWidth(), primary = false, enabled = !s.vaultError)
        Spacer(Modifier.height(6.dp))
        T(stringResource(R.string.about), weight = FontWeight.SemiBold, heading = true)
        T(stringResource(R.string.about_body), size = 14.sp, color = pal.muted)
        T(stringResource(R.string.version, "0.1.1-test"), size = 13.sp, color = pal.muted)
        Spacer(Modifier.height(12.dp))
    }
}

@Composable
fun ExportScreen(s: AppState) {
    BackHandler { s.screen = Screen.Settings }
    val ctx = LocalContext.current
    val scope = rememberCoroutineScope()
    var pw1 by remember { mutableStateOf("") }
    var pw2 by remember { mutableStateOf("") }
    var busy by remember { mutableStateOf(false) }
    var err by remember { mutableStateOf<Int?>(null) }
    val snapshot = remember { s.accounts.map { Account(it.id, it.issuer, it.name, it.secret.copyOf(), it.algo, it.digits, it.period) } }
    DisposableEffect(Unit) { onDispose { for (a in snapshot) a.secret.fill(0) } }
    val done = stringResource(R.string.export_done)
    val fail = stringResource(R.string.export_fail)
    val create = rememberLauncherForActivityResult(ActivityResultContracts.CreateDocument("application/octet-stream")) { uri ->
        val data = s.pendingExport
        s.pendingExport = null
        if (uri != null && data != null) scope.launch {
            val ok = withContext(Dispatchers.IO) {
                try { ctx.contentResolver.openOutputStream(uri, "wt")!!.use { it.write(data) }; true } catch (e: Exception) { false }
            }
            s.message = if (ok) done else fail
        }
    }
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(14.dp)) {
        TopBar(stringResource(R.string.export_enc), stringResource(R.string.back)) { s.screen = Screen.Settings }
        T(stringResource(R.string.export_note), color = pal.muted)
        Field(stringResource(R.string.backup_password), pw1, { pw1 = it }, password = true)
        Field(stringResource(R.string.backup_password2), pw2, { pw2 = it }, password = true)
        err?.let { T(stringResource(it), color = pal.danger, modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite }) }
        if (busy) T(stringResource(R.string.working), color = pal.muted, modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite })
        Btn(stringResource(R.string.export_save), {
            when {
                pw1.length < ExportCrypto.MIN_PASSWORD -> err = R.string.err_pw_short
                pw1 != pw2 -> err = R.string.err_pw_match
                else -> {
                    err = null; busy = true
                    val pw = pw1.toCharArray()
                    scope.launch {
                        val data = withContext(Dispatchers.Default) {
                            try { ExportCrypto.encrypt(Codec.toJson(snapshot), pw) } catch (e: Exception) { null }
                        }
                        pw.fill('0'); pw1 = ""; pw2 = ""; busy = false
                        if (data == null) s.message = fail else { s.pendingExport = data; s.screen = Screen.Settings; create.launch("ryovx-backup.ryovx") }
                    }
                }
            }
        }, Modifier.fillMaxWidth().padding(bottom = 12.dp), enabled = !busy)
    }
}

@Composable
fun ImportScreen(s: AppState) {
    BackHandler { s.pendingImport = null; s.screen = Screen.Settings }
    val scope = rememberCoroutineScope()
    var pw by remember { mutableStateOf("") }
    var busy by remember { mutableStateOf(false) }
    val fail = stringResource(R.string.import_fail)
    val ctxRes = LocalContext.current
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(14.dp)) {
        TopBar(stringResource(R.string.import_backup), stringResource(R.string.back)) { s.pendingImport = null; s.screen = Screen.Settings }
        T(stringResource(R.string.import_enter), color = pal.muted)
        Field(stringResource(R.string.backup_password), pw, { pw = it }, password = true)
        if (busy) T(stringResource(R.string.working), color = pal.muted, modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite })
        Btn(stringResource(R.string.import_go), {
            val data = s.pendingImport ?: return@Btn
            scope.launch {
                busy = true
                val chars = pw.toCharArray()
                val imported = withContext(Dispatchers.Default) {
                    ExportCrypto.decrypt(data, chars)?.let { runCatching { Codec.fromJson(it) }.getOrNull() }
                }
                chars.fill('0'); busy = false
                if (imported == null) s.message = fail else {
                    val fresh = imported.filter { n -> s.accounts.none { it.sameKeyAs(n) } }
                    val n = fresh.size
                    s.save(s.accounts + fresh) {
                        s.message = ctxRes.getString(R.string.import_done, n)
                        pw = ""; s.pendingImport = null; s.screen = Screen.List
                    }
                }
            }
        }, Modifier.fillMaxWidth().padding(bottom = 12.dp), enabled = !busy && pw.isNotEmpty())
    }
}
