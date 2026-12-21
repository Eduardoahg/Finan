package com.finanapp.finan_app

// Mirror of lib/features/inbox/domain/notification_text_filter.dart; cases in
// test/features/inbox/fixtures/notification_filter_cases.json.

/**
 * Filters for untrusted notification text. Pure Kotlin, no Android APIs.
 *
 * Word split is `[^a-z0-9]+` (not `\b`) on lowercased, accent-stripped text.
 * Digits are ASCII only (`[0-9]`, never `\d`). Mask separators are `[ \-./]`.
 */
object NotificationFilter {
    const val MAX_CHARS = 2000

    private val otpWords = setOf(
        "codigo",
        "clave",
        "otp",
        "token",
        "contrasena",
        "pin",
        "verificacion",
        "code",
        "passcode",
        "password",
    )

    private val accents = mapOf(
        'á' to 'a',
        'é' to 'e',
        'í' to 'i',
        'ó' to 'o',
        'ú' to 'u',
        'ü' to 'u',
        'ñ' to 'n',
    )

    private val nonWord = Regex("[^a-z0-9]+")

    // Digit run of 8+ digits with single space/hyphen/dot/slash separators.
    private val longNumber = Regex("[0-9](?:[ \\-./]?[0-9]){7,}")

    /** Lowercase and strip accents with a fixed table. */
    private fun normalize(text: String): String {
        val lower = text.lowercase()
        val out = StringBuilder(lower.length)
        for (ch in lower) {
            // Drop combining marks U+0300–U+036F (decomposed accents).
            if (ch.code in 0x300..0x36F) continue
            out.append(accents[ch] ?: ch)
        }
        return out.toString()
    }

    private fun words(text: String): Set<String> =
        normalize(text).split(nonWord).filter { it.isNotEmpty() }.toSet()

    /** True when the text contains an OTP/credential word (whole word). */
    fun isVerificationCode(text: String): Boolean = words(text).any { it in otpWords }

    /** Replaces every 8+ digit run by `••••` + its last 4 digits. */
    fun mask(text: String): String = longNumber.replace(text) { m ->
        val digits = m.value.filter { it in '0'..'9' }
        "••••" + digits.takeLast(4)
    }

    /** Cut to [MAX_CHARS] UTF-16 units, then mask. */
    fun prepare(text: String): String = mask(text.take(MAX_CHARS))
}
