package com.finanapp.finan_app

import android.content.Context
import org.json.JSONObject
import java.io.File
import java.util.UUID

/** One captured notification waiting for Dart. The text is already filtered. */
data class QueueEntry(
    val id: String,
    val packageName: String,
    val appLabel: String,
    val postedAtMs: Long,
    val notificationKey: String,
    val text: String,
) {
    fun toMap(): Map<String, Any> = mapOf(
        "id" to id,
        "packageName" to packageName,
        "appLabel" to appLabel,
        "postedAtMs" to postedAtMs,
        "notificationKey" to notificationKey,
        "text" to text,
    )

    fun toJson(): String = JSONObject()
        .put("id", id)
        .put("packageName", packageName)
        .put("appLabel", appLabel)
        .put("postedAtMs", postedAtMs)
        .put("notificationKey", notificationKey)
        .put("text", text)
        .toString()

    companion object {
        fun create(
            packageName: String,
            appLabel: String,
            postedAtMs: Long,
            notificationKey: String,
            text: String,
        ) = QueueEntry(UUID.randomUUID().toString(), packageName, appLabel, postedAtMs, notificationKey, text)

        /** Null when the line is not a complete entry. */
        fun fromJson(line: String): QueueEntry? = try {
            val o = JSONObject(line)
            val postedAt = o.get("postedAtMs")
            if (postedAt !is Number) {
                null
            } else {
                QueueEntry(
                    id = o.get("id") as String,
                    packageName = o.get("packageName") as String,
                    appLabel = o.get("appLabel") as String,
                    postedAtMs = postedAt.toLong(),
                    notificationKey = o.get("notificationKey") as String,
                    text = o.get("text") as String,
                )
            }
        } catch (e: Exception) {
            null
        }
    }
}

/**
 * Private queue file `filesDir/notification_queue.jsonl`, one JSON entry per
 * line. At most [MAX_ENTRIES] entries and [MAX_AGE_MS] old: the oldest go
 * first. Writes are atomic (temp file + rename). Shared by the listener
 * service and the method channel, which run in the same process.
 */
object NotificationQueue {
    private const val FILE_NAME = "notification_queue.jsonl"
    const val MAX_ENTRIES = 200
    const val MAX_AGE_MS = 30L * 24 * 60 * 60 * 1000

    private fun file(context: Context) = File(context.applicationContext.filesDir, FILE_NAME)

    @Synchronized
    fun append(context: Context, entry: QueueEntry) {
        write(context, prune(load(context).entries + entry))
    }

    /** Entries oldest first. Unreadable or expired lines are purged from the file. */
    @Synchronized
    fun read(context: Context): List<QueueEntry> {
        val loaded = load(context)
        val kept = prune(loaded.entries)
        if (loaded.dropped || kept.size != loaded.entries.size) write(context, kept)
        return kept
    }

    @Synchronized
    fun remove(context: Context, ids: Set<String>) {
        if (ids.isEmpty()) return
        val loaded = load(context)
        val kept = loaded.entries.filterNot { it.id in ids }
        if (loaded.dropped || kept.size != loaded.entries.size) write(context, kept)
    }

    @Synchronized
    fun clear(context: Context) {
        file(context).delete()
        File(file(context).path + ".tmp").delete()
    }

    private class Loaded(val entries: List<QueueEntry>, val dropped: Boolean)

    private fun load(context: Context): Loaded {
        val f = file(context)
        if (!f.exists()) return Loaded(emptyList(), false)
        val entries = mutableListOf<QueueEntry>()
        var dropped = false
        try {
            f.forEachLine(Charsets.UTF_8) { line ->
                if (line.isBlank()) return@forEachLine
                val entry = QueueEntry.fromJson(line)
                if (entry == null) dropped = true else entries.add(entry)
            }
        } catch (e: Exception) {
            // Unreadable file: start over rather than keep failing.
            return Loaded(emptyList(), true)
        }
        return Loaded(entries, dropped)
    }

    /** Drops entries older than 30 days, then keeps the newest [MAX_ENTRIES]. */
    private fun prune(entries: List<QueueEntry>): List<QueueEntry> {
        val cutoff = System.currentTimeMillis() - MAX_AGE_MS
        return entries
            .filter { it.postedAtMs >= cutoff }
            .sortedBy { it.postedAtMs }
            .takeLast(MAX_ENTRIES)
    }

    private fun write(context: Context, entries: List<QueueEntry>) {
        val target = file(context)
        if (entries.isEmpty()) {
            target.delete()
            return
        }
        val tmp = File(target.path + ".tmp")
        tmp.writeText(entries.joinToString(separator = "\n", postfix = "\n") { it.toJson() }, Charsets.UTF_8)
        if (!tmp.renameTo(target)) {
            tmp.delete()
            throw java.io.IOException("queue rename failed")
        }
    }
}
