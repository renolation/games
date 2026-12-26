package com.renolation.music

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.BitmapShader
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Shader
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject

class PlayerWidget : HomeWidget()
class CoverWidget : HomeWidget()
class AlbumsWidget : HomeWidget()

/** Hệ thống gọi khi người dùng đặt widget, khởi động lại máy hoặc cập nhật app. */
abstract class HomeWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        HomeWidgets(context).draw(javaClass)
    }
}

/** Vẽ widget theo thông tin gần nhất phía Dart gửi sang. */
class HomeWidgets(private val context: Context) {
    private val manager = AppWidgetManager.getInstance(context)
    private val saved = context.getSharedPreferences("home_widget", Context.MODE_PRIVATE)

    /** Null khi chưa phát bài nào. Giữ lại vì widget phải vẽ được khi app chưa chạy. */
    private val state: JSONObject
        get() = JSONObject(saved.getString("state", null) ?: "{}")

    fun save(json: String) = saved.edit().putString("state", json).apply()

    fun drawAll() = listOf(PlayerWidget::class.java, CoverWidget::class.java, AlbumsWidget::class.java)
        .forEach(::draw)

    fun draw(type: Class<out HomeWidget>) {
        val widget = ComponentName(context, type)
        // Không ai đặt widget này thì khỏi mở ảnh bìa.
        if (manager.getAppWidgetIds(widget).isEmpty()) return
        val views = when (type) {
            PlayerWidget::class.java -> player()
            CoverWidget::class.java -> cover()
            else -> albums()
        }
        manager.updateAppWidget(widget, views)
    }

    /** Chỉ sửa thanh tiến trình, không gửi lại ảnh bìa. */
    fun drawProgress(progress: Int) {
        val ids = manager.getAppWidgetIds(ComponentName(context, PlayerWidget::class.java))
        if (ids.isEmpty()) return
        val views = RemoteViews(context.packageName, R.layout.widget_player)
        views.setProgressBar(R.id.widget_progress, 1000, progress, false)
        manager.partiallyUpdateAppWidget(ids, views)
    }

    private fun player() = RemoteViews(context.packageName, R.layout.widget_player).apply {
        val now = state
        val hasSong = now.has("title")
        setTextViewText(
            R.id.widget_title,
            if (hasSong) now.getString("title") else context.getString(R.string.widget_nothing),
        )
        setTextViewText(R.id.widget_artist, now.optString("artist"))
        setImageViewBitmap(R.id.widget_art, picture(now.optString("art"), 180, 8 / 60f))
        setImageViewBitmap(R.id.widget_mark, picture("", 72, 6 / 24f))
        setProgressBar(R.id.widget_progress, 1000, now.optInt("progress"), false)
        val isFavourite = now.optBoolean("isFavourite")
        setImageViewResource(
            R.id.widget_favourite,
            if (isFavourite) R.drawable.widget_favourite_on else R.drawable.widget_favourite,
        )
        setContentDescription(
            R.id.widget_favourite,
            context.getString(
                if (isFavourite) R.string.widget_favourite_remove else R.string.widget_favourite_add,
            ),
        )
        setImageViewResource(
            R.id.widget_shuffle,
            if (now.optBoolean("isShuffled")) R.drawable.widget_shuffle_on else R.drawable.widget_shuffle,
        )
        setPlayButton(now)
        for ((button, action) in listOf(
            R.id.widget_favourite to "favourite",
            R.id.widget_previous to "previous",
            R.id.widget_next to "next",
            R.id.widget_shuffle to "shuffle",
        )) {
            // Chưa có bài thì mọi nút đều mở app.
            setOnClickPendingIntent(button, if (hasSong) press(action) else openApp())
        }
        setOnClickPendingIntent(android.R.id.background, openApp())
    }

    private fun cover() = RemoteViews(context.packageName, R.layout.widget_cover).apply {
        val now = state
        setImageViewBitmap(R.id.widget_art, picture(now.optString("art"), 480, 0f))
        if (now.has("title")) setContentDescription(R.id.widget_art, now.getString("title"))
        setPlayButton(now)
        setOnClickPendingIntent(android.R.id.background, openApp())
    }

    private fun albums() = RemoteViews(context.packageName, R.layout.widget_albums).apply {
        val albums = state.optJSONArray("albums")
        for ((i, cell) in listOf(
            R.id.widget_album_1, R.id.widget_album_2, R.id.widget_album_3, R.id.widget_album_4,
        ).withIndex()) {
            val album = albums?.optJSONObject(i)
            setViewVisibility(cell, if (album == null) View.INVISIBLE else View.VISIBLE)
            if (album == null) continue
            setImageViewBitmap(cell, picture(album.optString("art"), 180, 6 / 54f))
            setContentDescription(cell, album.getString("title"))
            setOnClickPendingIntent(cell, press("album", album.getString("key")))
        }
        setOnClickPendingIntent(android.R.id.background, openApp())
    }

    private fun RemoteViews.setPlayButton(now: JSONObject) {
        // Hệ thống đóng app thì nhạc đã dừng, dù lần gửi cuối là đang phát.
        val isPlaying = now.optBoolean("isPlaying") && HomeWidgetPlugin.isRunning
        setImageViewResource(
            R.id.widget_play,
            if (isPlaying) R.drawable.widget_pause else R.drawable.widget_play,
        )
        setContentDescription(
            R.id.widget_play,
            context.getString(if (isPlaying) R.string.widget_pause else R.string.widget_play),
        )
        setOnClickPendingIntent(R.id.widget_play, if (now.has("title")) press("toggle") else openApp())
    }

    private fun press(action: String, argument: String? = null): PendingIntent = PendingIntent.getBroadcast(
        context,
        0,
        // Hai intent chỉ khác phần extra thì dùng chung một PendingIntent, nên
        // nút và album nằm trong địa chỉ.
        Intent(context, WidgetButtonReceiver::class.java)
            .setData(Uri.Builder().scheme("widget").authority(action).appendPath(argument ?: "").build()),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

    private fun openApp(): PendingIntent = PendingIntent.getActivity(
        context,
        0,
        Intent(context, MainActivity::class.java)
            .setAction(Intent.ACTION_MAIN)
            .addCategory(Intent.CATEGORY_LAUNCHER),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

    /**
     * Ảnh vuông bo góc. Ảnh gốc có thể rộng vài nghìn điểm, gửi nguyên sang màn
     * hình chính sẽ vượt giới hạn bộ nhớ của widget. Không có ảnh thì dùng logo.
     */
    private fun picture(path: String, side: Int, corner: Float): Bitmap {
        val source = decode(path, side)
        val result = Bitmap.createBitmap(side, side, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(result)
        val square = source ?: Bitmap.createBitmap(side, side, Bitmap.Config.ARGB_8888).also {
            context.getDrawable(R.drawable.widget_logo)!!.apply {
                setBounds(0, 0, side, side)
                draw(Canvas(it))
            }
        }
        val scale = side.toFloat() / minOf(square.width, square.height)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
        paint.shader = BitmapShader(square, Shader.TileMode.CLAMP, Shader.TileMode.CLAMP).apply {
            setLocalMatrix(
                android.graphics.Matrix().apply {
                    setScale(scale, scale)
                    postTranslate((side - square.width * scale) / 2, (side - square.height * scale) / 2)
                },
            )
        }
        canvas.drawRoundRect(0f, 0f, side.toFloat(), side.toFloat(), corner * side, corner * side, paint)
        return result
    }

    private fun decode(path: String, side: Int): Bitmap? {
        if (path.isEmpty()) return null
        val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, options)
        val shortest = minOf(options.outWidth, options.outHeight)
        if (shortest <= 0) return null
        var sample = 1
        while (shortest / (sample * 2) >= side) sample *= 2
        return BitmapFactory.decodeFile(path, BitmapFactory.Options().apply { inSampleSize = sample })
    }
}
