package com.ryovx.auth

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Rect
import android.util.Base64
import java.io.ByteArrayOutputStream
import java.io.InputStream
import java.net.IDN
import java.net.Inet4Address
import java.net.Inet6Address
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.Socket
import javax.net.ssl.HttpsURLConnection
import javax.net.ssl.SSLSocket
import javax.net.ssl.SSLSocketFactory

object IconFetch {
    const val MAX_HTML = 256 * 1024
    const val MAX_ICON = 768 * 1024
    const val MAX_REDIRECTS = 3
    const val TIMEOUT_MS = 8000
    const val OUT_SIZE = 256
    const val TOTAL_MS = 25000L
    const val MAX_ICO_ENTRIES = 64

    class Ctx(val end: Long) {
        @Volatile var socket: Socket? = null
        @Volatile var done = false
    }

    private val ctx = ThreadLocal<Ctx?>()

    private fun left(): Int {
        val c = ctx.get() ?: return TIMEOUT_MS
        val r = c.end - System.currentTimeMillis()
        if (c.done || r <= 0) throw Fail("time")
        return minOf(r, TIMEOUT_MS.toLong()).toInt()
    }

    class Fail(val code: String) : Exception(code)

    class Resp(val status: Int, val headers: Map<String, String>, val body: ByteArray, val host: String, val path: String)

    fun normalizeDomain(raw: String): String? {
        var d = raw.trim().lowercase()
        if (d.startsWith("https://")) d = d.substring(8)
        val cut = d.indexOf('/')
        if (cut >= 0) d = d.substring(0, cut)
        if (d.endsWith(".")) d = d.dropLast(1)
        if (d.isEmpty() || d.length > 253) return null
        if (d.any { it.code > 127 }) d = try { IDN.toASCII(d) } catch (e: Exception) { return null }
        if (d == "localhost" || d.endsWith(".local") || d.endsWith(".localhost") || d.endsWith(".internal") || d.endsWith(".lan") || d.endsWith(".home.arpa")) return null
        val labels = d.split('.')
        if (labels.size < 2) return null
        val ok = Regex("^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$")
        if (labels.any { !ok.matches(it) }) return null
        if (labels.last().all { it.isDigit() }) return null
        return d
    }

    fun publicAddress(a: InetAddress): Boolean {
        if (a.isAnyLocalAddress || a.isLoopbackAddress || a.isLinkLocalAddress || a.isSiteLocalAddress || a.isMulticastAddress) return false
        val b = a.address
        if (a is Inet4Address) {
            val x = b[0].toInt() and 255
            val y = b[1].toInt() and 255
            val z = b[2].toInt() and 255
            if (x == 0 || x >= 224) return false
            if (x == 100 && y in 64..127) return false
            if (x == 192 && y == 0 && (z == 0 || z == 2)) return false
            if (x == 192 && y == 88 && z == 99) return false
            if (x == 198 && (y == 18 || y == 19)) return false
            if (x == 198 && y == 51 && z == 100) return false
            if (x == 203 && y == 0 && z == 113) return false
            return true
        }
        if (a is Inet6Address) {
            val f = b[0].toInt() and 255
            if ((f and 0xFE) == 0xFC) return false
            if (f == 0xFE && (b[1].toInt() and 0xC0) == 0x80) return false
            if (f == 0x20 && b[1].toInt() == 0x01 && b[2].toInt() == 0x0d && (b[3].toInt() and 255) == 0xb8) return false
            val mapped = (0..9).all { b[it].toInt() == 0 } && (b[10].toInt() and 255) == 255 && (b[11].toInt() and 255) == 255
            if (mapped) return publicAddress(InetAddress.getByAddress(b.copyOfRange(12, 16)))
            val nat64 = b[0].toInt() == 0 && b[1].toInt() == 0x64.toByte().toInt() && (b[2].toInt() and 255) == 0xff && (b[3].toInt() and 255) == 0x9b && (4..11).all { b[it].toInt() == 0 }
            if (nat64) return publicAddress(InetAddress.getByAddress(b.copyOfRange(12, 16)))
            if ((0..14).all { b[it].toInt() == 0 }) return false
            return true
        }
        return false
    }

    private val secondLevel = setOf("co", "com", "org", "net", "gov", "edu", "ac", "or", "ne", "go")

    fun site(h: String): String {
        val l = h.split('.')
        if (l.size <= 2) return h
        val n = if (l.last().length == 2 && l[l.size - 2] in secondLevel) 3 else 2
        return l.takeLast(minOf(n, l.size)).joinToString(".")
    }

    fun sameSite(a: String, b: String): Boolean = site(a) == site(b)

    fun request(host: String, path: String, maxBody: Int, accept: String): Resp {
        left()
        val all = try { InetAddress.getAllByName(host).toList() } catch (e: Exception) { throw Fail("dns") }
        val addrs = all.filter { publicAddress(it) }
        if (addrs.isEmpty()) throw Fail(if (all.isEmpty()) "dns" else "blocked")
        var last: Exception? = null
        for (addr in addrs) {
            val plain = Socket()
            ctx.get()?.socket = plain
            try {
                plain.soTimeout = left()
                plain.connect(InetSocketAddress(addr, 443), left())
                if (!publicAddress(plain.inetAddress)) throw Fail("blocked")
                val ssl = (SSLSocketFactory.getDefault() as SSLSocketFactory).createSocket(plain, host, 443, true) as SSLSocket
                ssl.soTimeout = left()
                ssl.startHandshake()
                if (!HttpsURLConnection.getDefaultHostnameVerifier().verify(host, ssl.session)) throw Fail("tls")
                val req = "GET $path HTTP/1.1\r\nHost: $host\r\nUser-Agent: Mozilla/5.0 (Linux; Android 14; Mobile) RyovxAuthenticator/1.0\r\nAccept: $accept\r\nAccept-Encoding: identity\r\nConnection: close\r\n\r\n"
                ssl.outputStream.write(req.toByteArray(Charsets.US_ASCII))
                ssl.outputStream.flush()
                return readResponse(ssl.inputStream, maxBody, host, path)
            } catch (e: Fail) {
                throw e
            } catch (e: Exception) {
                if (ctx.get()?.done == true) throw Fail("time")
                last = e
            } finally {
                try { plain.close() } catch (_: Exception) {}
            }
        }
        throw Fail("net")
    }

    private fun readLine(i: InputStream): String? {
        val sb = StringBuilder()
        while (sb.length < 8192) {
            left()
            val c = i.read()
            if (c < 0) return if (sb.isEmpty()) null else sb.toString()
            if (c == '\n'.code) return sb.toString().trimEnd('\r')
            sb.append(c.toChar())
        }
        throw Fail("net")
    }

    private fun readResponse(i: InputStream, maxBody: Int, host: String, path: String): Resp {
        val status = readLine(i)?.split(' ')?.getOrNull(1)?.toIntOrNull() ?: throw Fail("net")
        val headers = HashMap<String, String>()
        var n = 0
        while (true) {
            val ln = readLine(i) ?: break
            if (ln.isEmpty()) break
            if (++n > 100) throw Fail("net")
            val k = ln.indexOf(':')
            if (k > 0) headers[ln.substring(0, k).trim().lowercase()] = ln.substring(k + 1).trim()
        }
        val out = ByteArrayOutputStream()
        if (status in 300..399 || status == 204 || status == 304) return Resp(status, headers, out.toByteArray(), host, path)
        val chunked = headers["transfer-encoding"]?.lowercase()?.contains("chunked") == true
        val len = headers["content-length"]?.toLongOrNull()
        if (len != null && len > maxBody) throw Fail("big")
        if (chunked) {
            while (true) {
                val sz = readLine(i)?.substringBefore(';')?.trim()?.toIntOrNull(16) ?: throw Fail("net")
                if (sz == 0) break
                if (out.size() + sz > maxBody) throw Fail("big")
                copy(i, out, sz)
                readLine(i)
            }
        } else if (len != null) {
            copy(i, out, len.toInt())
        } else {
            val buf = ByteArray(4096)
            while (true) {
                val r = i.read(buf)
                if (r < 0) break
                if (out.size() + r > maxBody) throw Fail("big")
                out.write(buf, 0, r)
            }
        }
        return Resp(status, headers, out.toByteArray(), host, path)
    }

    private fun copy(i: InputStream, out: ByteArrayOutputStream, n: Int) {
        var left = n
        val buf = ByteArray(4096)
        while (left > 0) {
            left()
            val r = i.read(buf, 0, minOf(buf.size, left))
            if (r < 0) throw Fail("net")
            out.write(buf, 0, r)
            left -= r
        }
    }

    fun get(host0: String, path0: String, maxBody: Int, accept: String, home: String): Resp {
        var host = host0
        var path = path0
        var hops = 0
        while (true) {
            val r = request(host, path, maxBody, accept)
            if (r.status in 301..308 && r.status != 304 && r.status != 305 && r.status != 306) {
                if (++hops > MAX_REDIRECTS) throw Fail("redirect")
                val loc = r.headers["location"] ?: throw Fail("redirect")
                val t = resolve(host, path, loc) ?: throw Fail("redirect")
                if (!sameSite(t.first, home)) throw Fail("redirect")
                host = t.first
                path = t.second
                continue
            }
            if (r.status != 200) throw Fail("status")
            return r
        }
    }

    fun resolve(host: String, path: String, ref: String): Pair<String, String>? {
        val r = ref.trim()
        if (r.isEmpty() || r.length > 2048 || r.any { it.code < 33 || it.code > 126 }) return null
        if (r.startsWith("https://")) {
            val rest = r.substring(8)
            val cut = rest.indexOfFirst { it == '/' || it == '?' || it == '#' }
            val auth = if (cut < 0) rest else rest.substring(0, cut)
            if (auth.contains('@') || auth.contains(':')) return null
            val h = normalizeDomain(auth) ?: return null
            var p = if (cut < 0) "/" else rest.substring(cut)
            if (!p.startsWith("/")) p = "/$p"
            return Pair(h, p.substringBefore('#'))
        }
        if (r.contains("://") || r.startsWith("//") || r.startsWith("data:") || r.startsWith("javascript:")) return null
        val clean = r.substringBefore('#')
        if (clean.startsWith("/")) return Pair(host, clean)
        val base = path.substringBefore('?').substringBeforeLast('/', "")
        return Pair(host, "$base/$clean")
    }

    fun iconLinks(html: String, host: String, path: String): List<Pair<String, String>> {
        val out = ArrayList<Triple<Int, String, String>>()
        val tag = Regex("<link\\b[^>]*>", RegexOption.IGNORE_CASE)
        for (m in tag.findAll(html)) {
            val t = m.value
            val rel = Regex("rel\\s*=\\s*[\"']([^\"']*)[\"']", RegexOption.IGNORE_CASE).find(t)?.groupValues?.get(1)?.lowercase() ?: continue
            if (!rel.split(' ').any { it == "icon" || it == "apple-touch-icon" || it == "shortcut" }) continue
            val href = Regex("href\\s*=\\s*[\"']([^\"']*)[\"']", RegexOption.IGNORE_CASE).find(t)?.groupValues?.get(1) ?: continue
            val sz = Regex("sizes\\s*=\\s*[\"'](\\d+)x\\d+", RegexOption.IGNORE_CASE).find(t)?.groupValues?.get(1)?.toIntOrNull() ?: 0
            val target = resolve(host, path, href.replace("&amp;", "&")) ?: continue
            if (!sameSite(target.first, host)) continue
            out.add(Triple(sz + (if (rel.contains("apple")) 1 else 0), target.first, target.second))
        }
        return out.sortedByDescending { it.first }.take(3).map { Pair(it.second, it.third) }
    }

    private fun u8(b: ByteArray, o: Int) = b[o].toInt() and 255
    private fun u16(b: ByteArray, o: Int) = u8(b, o) or (u8(b, o + 1) shl 8)
    private fun u32(b: ByteArray, o: Int) = u16(b, o).toLong() or (u16(b, o + 2).toLong() shl 16)

    fun isIco(b: ByteArray) = b.size >= 22 && u16(b, 0) == 0 && u16(b, 2) == 1 && u16(b, 4) in 1..MAX_ICO_ENTRIES

    private fun isPng(b: ByteArray, o: Int, n: Int) =
        n >= 8 && u8(b, o) == 0x89 && b[o + 1] == 'P'.code.toByte() && b[o + 2] == 'N'.code.toByte() && b[o + 3] == 'G'.code.toByte()

    fun decodeIco(b: ByteArray): Bitmap {
        val count = u16(b, 4)
        if (b.size < 6 + count * 16) throw Fail("image")
        var best = -1
        var bestScore = -1
        for (k in 0 until count) {
            val e = 6 + k * 16
            val w = if (u8(b, e) == 0) 256 else u8(b, e)
            val h = if (u8(b, e + 1) == 0) 256 else u8(b, e + 1)
            val size = u32(b, e + 8)
            val off = u32(b, e + 12)
            if (size <= 0 || off < 0 || off + size > b.size) continue
            val score = minOf(w, h)
            if (score > bestScore) {
                bestScore = score
                best = k
            }
        }
        if (best < 0) throw Fail("image")
        val e = 6 + best * 16
        val size = u32(b, e + 8).toInt()
        val off = u32(b, e + 12).toInt()
        if (isPng(b, off, size)) {
            val part = b.copyOfRange(off, off + size)
            return decodeRaster(part)
        }
        if (size < 40 || u32(b, off) < 40L) throw Fail("image")
        val hdr = u32(b, off).toInt()
        val w = u32(b, off + 4).toInt()
        val hh = u32(b, off + 8).toInt()
        val h = hh / 2
        val bpp = u16(b, off + 14)
        val comp = u32(b, off + 16)
        if (w <= 0 || h <= 0 || w > 256 || h > 256 || comp != 0L || (bpp != 32 && bpp != 24)) throw Fail("image")
        val rowBytes = ((w * bpp + 31) / 32) * 4
        val maskRow = ((w + 31) / 32) * 4
        val pix = off + hdr
        val maskStart = pix + rowBytes * h
        if (maskStart > off + size) throw Fail("image")
        val hasMask = maskStart + maskRow * h <= off + size
        val px = IntArray(w * h)
        var anyAlpha = false
        for (y in 0 until h) {
            val sy = h - 1 - y
            for (x in 0 until w) {
                val p = pix + sy * rowBytes + x * (bpp / 8)
                val bl = u8(b, p)
                val gr = u8(b, p + 1)
                val rd = u8(b, p + 2)
                var a = if (bpp == 32) u8(b, p + 3) else 255
                if (a != 0) anyAlpha = true
                px[y * w + x] = (a shl 24) or (rd shl 16) or (gr shl 8) or bl
            }
        }
        if (bpp == 32 && !anyAlpha) {
            for (i in px.indices) px[i] = px[i] or (255 shl 24)
        }
        if (hasMask && (bpp == 24 || !anyAlpha)) {
            for (y in 0 until h) {
                val sy = h - 1 - y
                for (x in 0 until w) {
                    val bit = (u8(b, maskStart + sy * maskRow + x / 8) shr (7 - x % 8)) and 1
                    if (bit == 1) px[y * w + x] = 0
                }
            }
        }
        return Bitmap.createBitmap(px, w, h, Bitmap.Config.ARGB_8888)
    }

    fun decodeRaster(bytes: ByteArray): Bitmap {
        val o = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(bytes, 0, bytes.size, o)
        if (o.outWidth <= 0 || o.outHeight <= 0 || o.outWidth > 4096 || o.outHeight > 4096) throw Fail("image")
        var s = 1
        while (o.outWidth / s > OUT_SIZE * 4 && o.outHeight / s > OUT_SIZE * 4) s *= 2
        return BitmapFactory.decodeByteArray(bytes, 0, bytes.size, BitmapFactory.Options().apply { inSampleSize = s }) ?: throw Fail("image")
    }

    fun toPng(bytes: ByteArray): ByteArray {
        val src = if (isIco(bytes)) decodeIco(bytes) else decodeRaster(bytes)
        val side = minOf(src.width, src.height)
        val crop = Rect((src.width - side) / 2, (src.height - side) / 2, (src.width + side) / 2, (src.height + side) / 2)
        val dst = Bitmap.createBitmap(OUT_SIZE, OUT_SIZE, Bitmap.Config.ARGB_8888)
        Canvas(dst).drawBitmap(src, crop, Rect(0, 0, OUT_SIZE, OUT_SIZE), android.graphics.Paint(android.graphics.Paint.FILTER_BITMAP_FLAG))
        val out = ByteArrayOutputStream()
        dst.compress(Bitmap.CompressFormat.PNG, 100, out)
        return out.toByteArray()
    }

    fun fetch(domain: String): String {
        val c = Ctx(System.currentTimeMillis() + TOTAL_MS)
        val box = arrayOfNulls<Any>(2)
        val t = Thread {
            ctx.set(c)
            try {
                box[0] = fetchInner(domain)
            } catch (e: Throwable) {
                box[1] = e
            }
        }
        t.isDaemon = true
        t.start()
        t.join(TOTAL_MS)
        if (t.isAlive) {
            c.done = true
            try { c.socket?.close() } catch (_: Exception) {}
            throw Fail("time")
        }
        val err = box[1]
        if (err != null) throw (err as? Fail) ?: Fail("net")
        return box[0] as String
    }

    fun manifestLink(html: String, host: String, path: String): Pair<String, String>? {
        for (m in Regex("<link\\b[^>]*>", RegexOption.IGNORE_CASE).findAll(html)) {
            val t = m.value
            val rel = Regex("rel\\s*=\\s*[\"']([^\"']*)[\"']", RegexOption.IGNORE_CASE).find(t)?.groupValues?.get(1)?.lowercase() ?: continue
            if (rel != "manifest") continue
            val href = Regex("href\\s*=\\s*[\"']([^\"']*)[\"']", RegexOption.IGNORE_CASE).find(t)?.groupValues?.get(1) ?: continue
            val target = resolve(host, path, href.replace("&amp;", "&")) ?: continue
            if (sameSite(target.first, host)) return target
        }
        return null
    }

    private fun manifestIcons(body: ByteArray, host: String, path: String): List<Pair<String, String>> {
        val out = ArrayList<Pair<Int, Pair<String, String>>>()
        try {
            val arr = org.json.JSONObject(String(body, Charsets.UTF_8)).optJSONArray("icons") ?: return emptyList()
            for (k in 0 until minOf(arr.length(), 24)) {
                val o = arr.optJSONObject(k) ?: continue
                val src = o.optString("src", "")
                val type = o.optString("type", "")
                if (src.isEmpty() || type.contains("svg") || src.substringBefore('?').lowercase().endsWith(".svg")) continue
                val sz = o.optString("sizes", "").split(' ').mapNotNull { it.substringBefore('x').toIntOrNull() }.maxOrNull() ?: 0
                val t = resolve(host, path, src) ?: continue
                if (!sameSite(t.first, host)) continue
                out.add(Pair(sz, t))
            }
        } catch (_: Throwable) {
            return emptyList()
        }
        return out.sortedByDescending { it.first }.take(2).map { it.second }
    }

    private fun fetchInner(domain: String): String {
        val host = normalizeDomain(domain) ?: throw Fail("bad")
        var candidates: List<Pair<String, String>> = emptyList()
        var final = Pair(host, "/")
        try {
            val page = get(host, "/", MAX_HTML, "text/html", host)
            final = Pair(page.host, page.path)
            val html = String(page.body, Charsets.UTF_8)
            candidates = iconLinks(html, page.host, page.path)
            val mf = manifestLink(html, page.host, page.path)
            if (mf != null) {
                try {
                    val m = get(mf.first, mf.second, MAX_HTML, "application/manifest+json,application/json", host)
                    candidates = manifestIcons(m.body, m.host, m.path) + candidates
                } catch (e: Fail) {
                    if (e.code == "blocked") throw e
                }
            }
        } catch (e: Fail) {
            if (e.code == "blocked" || e.code == "bad") throw e
        }
        val list = candidates + listOf(Pair(final.first, "/favicon.ico"))
        var err: Fail = Fail("icon")
        for ((h, p) in list) {
            try {
                val r = get(h, p, MAX_ICON, "image/*", host)
                return Base64.encodeToString(toPng(r.body), Base64.NO_WRAP)
            } catch (e: Fail) {
                if (e.code == "blocked") throw e
                err = e
            }
        }
        throw err
    }
}
