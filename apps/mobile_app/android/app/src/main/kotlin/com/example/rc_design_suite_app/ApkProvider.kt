package com.example.rc_design_suite_app

import android.content.ContentProvider
import android.content.ContentValues
import android.database.Cursor
import android.database.MatrixCursor
import android.net.Uri
import android.os.ParcelFileDescriptor
import android.provider.OpenableColumns
import java.io.File

/**
 * The one content:// door the system installer is allowed through.
 *
 * Android refuses a file:// URI passed from one app to another since 7.0, so a
 * downloaded APK has to reach the installer as content://. This provider answers
 * that door and nothing else: it serves files inside the app's own cache folder,
 * read only, and it is not exported, so only a caller holding the intent's read
 * grant can open one. It is written here rather than pulled from androidx so the
 * build needs no dependency it does not already have.
 */
class ApkProvider : ContentProvider() {
    override fun onCreate(): Boolean = true

    override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor =
        ParcelFileDescriptor.open(fileFor(uri), ParcelFileDescriptor.MODE_READ_ONLY)

    // The installer asks for the display name and the size before it opens the
    // file; a provider that answers nothing here shows up as an unnamed package.
    override fun query(
        uri: Uri,
        projection: Array<out String>?,
        selection: String?,
        selectionArgs: Array<out String>?,
        sortOrder: String?,
    ): Cursor {
        val file = fileFor(uri)
        val columns = projection
            ?: arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE)
        val cursor = MatrixCursor(columns, 1)
        val row = cursor.newRow()
        for (column in columns) {
            when (column) {
                OpenableColumns.DISPLAY_NAME -> row.add(file.name)
                OpenableColumns.SIZE -> row.add(file.length())
                else -> row.add(null)
            }
        }
        return cursor
    }

    override fun getType(uri: Uri): String = "application/vnd.android.package-archive"

    override fun insert(uri: Uri, values: ContentValues?): Uri? = null

    override fun delete(uri: Uri, selection: String?, selectionArgs: Array<out String>?): Int = 0

    override fun update(
        uri: Uri,
        values: ContentValues?,
        selection: String?,
        selectionArgs: Array<out String>?,
    ): Int = 0

    private fun fileFor(uri: Uri): File {
        val name = uri.lastPathSegment ?: throw IllegalArgumentException("no file named")
        val dir = File(context!!.cacheDir, "update").canonicalFile
        val file = File(dir, name).canonicalFile
        // A path that climbs out of the folder is not ours to serve.
        if (!file.path.startsWith(dir.path + File.separator)) {
            throw IllegalArgumentException("outside the update folder")
        }
        if (!file.isFile) throw IllegalArgumentException("no such file")
        return file
    }
}
