package ir.hampardeh.hampardeh.security

import android.content.Context
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.os.Build
import android.os.Debug
import ir.hampardeh.hampardeh.BuildConfig
import java.io.File
import java.security.MessageDigest

/**
 * Layered, best-effort integrity signals. Each check is independent, cheap, wrapped in try/catch and never crashes
 * the app. None of them is proof on its own (root can be hidden, some OEM builds look "rooted"); the Dart side
 * weighs them together before restricting anything. See docs/SECURITY.md for limits and false positives.
 */
class SecurityChecks(private val ctx: Context) {

    fun assess(): Map<String, Any> {
        val signals = linkedSetOf<String>()
        fun check(name: String, block: () -> Boolean) {
            try {
                if (block()) signals.add(name)
            } catch (_: Throwable) {
                // a failing probe is not a signal
            }
        }
        check("root") { hasSuBinary() || hasRootPackages() }
        check("test_keys") { Build.TAGS?.contains("test-keys") == true }
        check("dangerous_props") { systemProp("ro.debuggable") == "1" || systemProp("ro.secure") == "0" }
        check("emulator") { looksLikeEmulator() }
        check("debugger") { Debug.isDebuggerConnected() || Debug.waitingForDebugger() || isDebuggableRelease() || tracerPid() > 0 }
        check("frida") { fridaInMaps() || fridaPortOpen() || fridaThreads() }
        check("hook_framework") { hookFrameworkPresent() }
        val sigOk = try { signatureMatches() } catch (_: Throwable) { true }
        if (!sigOk) signals.add("tampered_signature")
        return mapOf("signals" to signals.toList(), "signatureOk" to sigOk)
    }

    // ---------------------------------------------------------------- root

    private fun hasSuBinary(): Boolean {
        val paths = listOf(
            "/system/bin/su", "/system/xbin/su", "/sbin/su", "/system/su", "/system/bin/.ext/su",
            "/system/usr/we-need-root/su", "/data/local/su", "/data/local/bin/su", "/data/local/xbin/su",
            "/su/bin/su", "/system/sbin/su", "/vendor/bin/su", "/debug_ramdisk/su",
        )
        return paths.any { File(it).exists() }
    }

    private fun hasRootPackages(): Boolean {
        val pkgs = listOf(
            "com.topjohnwu.magisk", "io.github.vvb2060.magisk", "eu.chainfire.supersu", "com.koushikdutta.superuser",
            "com.noshufou.android.su", "com.kingroot.kinguser", "me.weishu.kernelsu", "com.thirdparty.superuser",
        )
        val pm = ctx.packageManager
        return pkgs.any { p ->
            try {
                pm.getPackageInfo(p, 0); true
            } catch (_: PackageManager.NameNotFoundException) {
                false
            }
        }
    }

    private fun systemProp(name: String): String? = try {
        val c = Class.forName("android.os.SystemProperties")
        c.getMethod("get", String::class.java).invoke(null, name) as String?
    } catch (_: Throwable) {
        null
    }

    // ---------------------------------------------------------------- emulator

    private fun looksLikeEmulator(): Boolean {
        val fp = Build.FINGERPRINT.lowercase()
        val model = Build.MODEL.lowercase()
        val hw = Build.HARDWARE.lowercase()
        var score = 0
        if (fp.startsWith("generic") || fp.contains("emulator") || fp.contains("sdk_gphone")) score++
        if (model.contains("emulator") || model.contains("android sdk built for") || model.contains("sdk_gphone")) score++
        if (hw.contains("goldfish") || hw.contains("ranchu") || hw.contains("vbox")) score++
        if (Build.PRODUCT.lowercase().contains("sdk")) score++
        if (File("/dev/qemu_pipe").exists() || File("/system/lib/libc_malloc_debug_qemu.so").exists()) score++
        return score >= 2
    }

    // ---------------------------------------------------------------- debugger

    private fun isDebuggableRelease(): Boolean =
        !BuildConfig.DEBUG && (ctx.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0

    private fun tracerPid(): Int {
        File("/proc/self/status").useLines { lines ->
            lines.forEach { l -> if (l.startsWith("TracerPid:")) return l.substringAfter(":").trim().toIntOrNull() ?: 0 }
        }
        return 0
    }

    // ---------------------------------------------------------------- instrumentation

    private fun fridaInMaps(): Boolean {
        val needles = listOf("frida", "gum-js-loop", "gadget", "linjector", "re.frida")
        File("/proc/self/maps").useLines { lines ->
            lines.forEach { l -> val x = l.lowercase(); if (needles.any { x.contains(it) }) return true }
        }
        return false
    }

    /** Default frida-server ports 27042/27043 listening on localhost (hex 69A2/69A3 in /proc/net/tcp). */
    private fun fridaPortOpen(): Boolean {
        for (f in listOf("/proc/net/tcp", "/proc/net/tcp6")) {
            val file = File(f)
            if (!file.canRead()) continue
            file.useLines { lines ->
                lines.drop(1).forEach { l ->
                    val local = l.trim().split(Regex("\\s+")).getOrNull(1) ?: return@forEach
                    val port = local.substringAfterLast(":")
                    if (port.equals("69A2", true) || port.equals("69A3", true)) return true
                }
            }
        }
        return false
    }

    private fun fridaThreads(): Boolean {
        val tasks = File("/proc/self/task").listFiles() ?: return false
        return tasks.any { t ->
            val name = try { File(t, "comm").readText().trim() } catch (_: Throwable) { "" }
            name == "gum-js-loop" || name == "gmain" && fridaInMaps() || name.startsWith("frida")
        }
    }

    private fun hookFrameworkPresent(): Boolean {
        val classes = listOf("de.robv.android.xposed.XposedBridge", "de.robv.android.xposed.XC_MethodHook", "org.lsposed.lspd.core.Main")
        if (classes.any { c -> try { Class.forName(c); true } catch (_: Throwable) { false } }) return true
        // stack inspection: hook frameworks appear in the call stack of the app process
        return Throwable().stackTrace.any { it.className.contains("xposed", true) || it.className.contains("substrate", true) }
    }

    // ---------------------------------------------------------------- integrity

    /** Compares the signing certificate with the release certificate pinned at build time (if configured). */
    @Suppress("DEPRECATION")
    private fun signatureMatches(): Boolean {
        val expected = BuildConfig.EXPECTED_SIGNATURE
        if (expected.isEmpty()) return true // not configured (debug/dev builds)
        val pm = ctx.packageManager
        val sigs = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val info = pm.getPackageInfo(ctx.packageName, PackageManager.GET_SIGNING_CERTIFICATES)
            val si = info.signingInfo ?: return false
            if (si.hasMultipleSigners()) si.apkContentsSigners else si.signingCertificateHistory
        } else {
            pm.getPackageInfo(ctx.packageName, PackageManager.GET_SIGNATURES).signatures
        } ?: return false
        val md = MessageDigest.getInstance("SHA-256")
        return sigs.any { s -> md.digest(s.toByteArray()).joinToString("") { "%02X".format(it) } == expected.uppercase().replace(":", "") }
    }
}
