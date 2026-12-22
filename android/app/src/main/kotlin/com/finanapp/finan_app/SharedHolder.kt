package com.finanapp.finan_app

/**
 * What another app shared to Finan and Dart has not taken yet. Process-wide
 * and in memory only: nothing is written to disk. One slot, the newest share
 * wins. An image (its bytes, at most 10 MB, or why they could not be read)
 * stays after [take] announces it, until [ShareChannel] reads it or [clear]
 * runs.
 */
object SharedHolder {
    sealed class Pending {
        data class Text(val text: String) : Pending()
        object Image : Pending()
    }

    /** A shared image: its [bytes], or the [failure] code (`tooLarge`, `unreadable`). */
    class SharedImage(val bytes: ByteArray?, val failure: String?)

    /** An image to read, tagged so a newer share is never dropped by an older read. */
    class ImageRef(val image: SharedImage, val generation: Long)

    @Volatile private var text: String? = null
    @Volatile private var image: SharedImage? = null
    @Volatile private var imageAnnounced = true
    @Volatile private var generation = 0L

    @Synchronized
    fun putText(value: String) {
        text = value
        image = null
        imageAnnounced = true
        generation++
    }

    @Synchronized
    fun putImage(value: SharedImage) {
        text = null
        image = value
        imageAnnounced = false
        generation++
    }

    /** Whether Dart has something new to take. */
    @Synchronized
    fun hasPending(): Boolean = text != null || (image != null && !imageAnnounced)

    /** Hands over what is new once; an image stays for [currentImage]. */
    @Synchronized
    fun take(): Pending? {
        text?.let {
            text = null
            return Pending.Text(it)
        }
        if (image != null && !imageAnnounced) {
            imageAnnounced = true
            return Pending.Image
        }
        return null
    }

    @Synchronized
    fun currentImage(): ImageRef? = image?.let { ImageRef(it, generation) }

    /** Forgets the image read under [ref], unless a newer share replaced it. */
    @Synchronized
    fun dropImage(ref: ImageRef) {
        if (generation == ref.generation) {
            image = null
            imageAnnounced = true
        }
    }

    @Synchronized
    fun clear() {
        text = null
        image = null
        imageAnnounced = true
        generation++
    }
}
