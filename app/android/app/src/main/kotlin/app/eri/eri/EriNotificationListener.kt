package app.eri.eri

import android.app.Notification
import android.content.ComponentName
import android.content.Context
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import io.flutter.plugin.common.EventChannel
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

/**
 * Reads notifications on the phone, but ONLY from the bank apps the vendor picked in Eri's settings.
 * Every other app (chat apps, SMS, everything) is ignored here, before anything is stored.
 *
 * Privacy: nothing here touches the network. Kept notifications go into a small queue file in the app's
 * private storage; the Flutter side drains it, parses it on the device and stores it in SQLite.
 *
 * Every kept notification is queued, even when the Flutter UI isn't running, so no alert is lost.
 * When the UI is listening, it also gets a ping to drain straight away.
 */
class EriNotificationListener : NotificationListenerService() {

    // Android (or a battery saver) can disconnect a listener; ask to be bound again straight away.
    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
        runCatching { requestRebind(ComponentName(this, EriNotificationListener::class.java)) }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        if (sbn.packageName == packageName) return
        val n = sbn.notification ?: return
        if (n.flags and Notification.FLAG_GROUP_SUMMARY != 0) return
        // only the bank apps the vendor ticked (Settings → Bank apps); nothing else is read
        if (sbn.packageName !in bankApps(applicationContext)) return

        val extras = n.extras
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString().orEmpty()
        // the expanded text has the full alert; the collapsed text is often cut short
        val text = (extras.getCharSequence(Notification.EXTRA_BIG_TEXT)
            ?: extras.getCharSequence(Notification.EXTRA_TEXT))?.toString().orEmpty()
        if (text.isBlank()) return

        val item = JSONObject()
            .put("package", sbn.packageName)
            .put("title", title)
            .put("text", text)
            .put("postedAt", sbn.postTime)
        enqueue(applicationContext.filesDir, item)
        sink?.success(null)
    }

    companion object {
        /** Set by MainActivity while the Flutter UI is listening. */
        @Volatile
        var sink: EventChannel.EventSink? = null

        private const val QUEUE = "eri_pending.jsonl"
        private val lock = Any()

        private const val PREFS = "eri"
        private const val BANKS_KEY = "bank_apps"

        /** Package names of the bank apps the vendor picked. Empty until they pick (nothing is read). */
        fun bankApps(ctx: Context): Set<String> =
            ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getStringSet(BANKS_KEY, emptySet()) ?: emptySet()

        fun setBankApps(ctx: Context, packages: Collection<String>) =
            ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                .putStringSet(BANKS_KEY, packages.toSet()).apply()

        fun enqueue(dir: File, item: JSONObject) = synchronized(lock) {
            File(dir, QUEUE).appendText(item.toString() + "\n")
        }

        /** Returns everything queued so far as a JSON array string, and empties the queue. */
        fun drain(dir: File): String = synchronized(lock) {
            val f = File(dir, QUEUE)
            val out = JSONArray()
            if (f.exists()) {
                f.readLines().filter { it.isNotBlank() }.forEach { line ->
                    runCatching { out.put(JSONObject(line)) }
                }
                f.writeText("")
            }
            out.toString()
        }
    }
}
