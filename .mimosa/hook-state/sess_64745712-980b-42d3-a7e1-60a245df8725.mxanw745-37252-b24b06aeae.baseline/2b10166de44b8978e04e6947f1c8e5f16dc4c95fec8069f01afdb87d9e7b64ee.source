package com.example.flutter_saver

import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

/**
 * JVM-only unit tests of the pure helper functions in [FlutterSaverPlugin].
 * These run without an Android device or emulator.
 *
 * Note: the expected directory values are the literal values of the
 * `Environment.DIRECTORY_*` constants ("Download", "Pictures", ...). The
 * mockable android.jar used for JVM tests strips the constants' field
 * values, so the test cannot read them at runtime.
 */
class FlutterSaverPluginTest {

    // ─────────────────────────────────────────────────────────────
    // mapToEnvironmentDirectory
    // ─────────────────────────────────────────────────────────────

    @Test
    fun `maps every uppercase key to its Environment directory`() {
        assertEquals("Download", FlutterSaverPlugin.mapToEnvironmentDirectory("DOWNLOADS"))
        assertEquals("Pictures", FlutterSaverPlugin.mapToEnvironmentDirectory("PICTURES"))
        assertEquals("Movies", FlutterSaverPlugin.mapToEnvironmentDirectory("MOVIES"))
        assertEquals("DCIM", FlutterSaverPlugin.mapToEnvironmentDirectory("DCIM"))
        assertEquals("Documents", FlutterSaverPlugin.mapToEnvironmentDirectory("DOCUMENTS"))
        assertEquals("Music", FlutterSaverPlugin.mapToEnvironmentDirectory("MUSIC"))
        assertEquals("Ringtones", FlutterSaverPlugin.mapToEnvironmentDirectory("RINGTONES"))
        assertEquals("Alarms", FlutterSaverPlugin.mapToEnvironmentDirectory("ALARMS"))
        assertEquals("Notifications", FlutterSaverPlugin.mapToEnvironmentDirectory("NOTIFICATIONS"))
        assertEquals("Podcasts", FlutterSaverPlugin.mapToEnvironmentDirectory("PODCASTS"))
    }

    @Test
    fun `mapToEnvironmentDirectory is case insensitive`() {
        assertEquals("Download", FlutterSaverPlugin.mapToEnvironmentDirectory("downloads"))
        assertEquals("Pictures", FlutterSaverPlugin.mapToEnvironmentDirectory("Pictures"))
    }

    @Test
    fun `mapToEnvironmentDirectory falls back to DOWNLOADS for unknown keys`() {
        assertEquals("Download", FlutterSaverPlugin.mapToEnvironmentDirectory("unknown"))
        assertEquals("Download", FlutterSaverPlugin.mapToEnvironmentDirectory(""))
    }

    // ─────────────────────────────────────────────────────────────
    // guessMimeType
    // ─────────────────────────────────────────────────────────────

    @Test
    fun `guesses image mime types`() {
        assertEquals("image/jpeg", FlutterSaverPlugin.guessMimeType("photo.jpg"))
        assertEquals("image/jpeg", FlutterSaverPlugin.guessMimeType("photo.jpeg"))
        assertEquals("image/png", FlutterSaverPlugin.guessMimeType("photo.png"))
        assertEquals("image/gif", FlutterSaverPlugin.guessMimeType("photo.gif"))
        assertEquals("image/webp", FlutterSaverPlugin.guessMimeType("photo.webp"))
        assertEquals("image/bmp", FlutterSaverPlugin.guessMimeType("photo.bmp"))
        assertEquals("image/heic", FlutterSaverPlugin.guessMimeType("photo.heic"))
    }

    @Test
    fun `guesses video mime types`() {
        assertEquals("video/mp4", FlutterSaverPlugin.guessMimeType("clip.mp4"))
        assertEquals("video/quicktime", FlutterSaverPlugin.guessMimeType("clip.mov"))
        assertEquals("video/x-msvideo", FlutterSaverPlugin.guessMimeType("clip.avi"))
        assertEquals("video/x-matroska", FlutterSaverPlugin.guessMimeType("clip.mkv"))
    }

    @Test
    fun `guesses audio mime types`() {
        assertEquals("audio/mpeg", FlutterSaverPlugin.guessMimeType("song.mp3"))
        assertEquals("audio/aac", FlutterSaverPlugin.guessMimeType("song.aac"))
        assertEquals("audio/wav", FlutterSaverPlugin.guessMimeType("song.wav"))
        assertEquals("audio/ogg", FlutterSaverPlugin.guessMimeType("song.ogg"))
        assertEquals("audio/flac", FlutterSaverPlugin.guessMimeType("song.flac"))
    }

    @Test
    fun `guesses document mime types`() {
        assertEquals("application/pdf", FlutterSaverPlugin.guessMimeType("doc.pdf"))
        assertEquals("text/plain", FlutterSaverPlugin.guessMimeType("doc.txt"))
        assertEquals("application/json", FlutterSaverPlugin.guessMimeType("doc.json"))
        assertEquals("text/xml", FlutterSaverPlugin.guessMimeType("doc.xml"))
        assertEquals("application/zip", FlutterSaverPlugin.guessMimeType("doc.zip"))
    }

    @Test
    fun `falls back to octet-stream for unknown or missing extensions`() {
        assertEquals("application/octet-stream", FlutterSaverPlugin.guessMimeType("archive.7z"))
        assertEquals("application/octet-stream", FlutterSaverPlugin.guessMimeType("noext"))
    }

    // ─────────────────────────────────────────────────────────────
    // isValidFileName (INVALID_ARGS predicate)
    // ─────────────────────────────────────────────────────────────

    @Test
    fun `accepts plain file names`() {
        assertTrue(FlutterSaverPlugin.isValidFileName("report.pdf"))
        assertTrue(FlutterSaverPlugin.isValidFileName("my file (1).txt"))
    }

    @Test
    fun `rejects blank names and names with path separators`() {
        assertFalse(FlutterSaverPlugin.isValidFileName(""))
        assertFalse(FlutterSaverPlugin.isValidFileName("   "))
        assertFalse(FlutterSaverPlugin.isValidFileName("dir/file.txt"))
        assertFalse(FlutterSaverPlugin.isValidFileName("dir\\file.txt"))
        assertFalse(FlutterSaverPlugin.isValidFileName("a/b\\c"))
    }
}
