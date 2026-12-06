package diatar.eu

import android.app.Presentation
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color
import android.os.Bundle
import android.view.Display
import android.view.View
import android.view.WindowManager
import android.widget.ImageView

/**
 * Full-screen surface shown by Android on a presentation display.
 *
 * Flutter renders the existing Diatar projector painter into PNG frames in
 * the main engine. Keeping this surface native avoids tying the TV's
 * orientation and lifecycle to the phone's Flutter view.
 */
internal class DiatarProjectorPresentation(
	context: Context,
	display: Display,
) : Presentation(context, display) {
	private lateinit var imageView: ImageView
	private var currentBitmap: Bitmap? = null
	private var previousBitmap: Bitmap? = null
	private var pendingFrame: ByteArray? = null

	override fun onCreate(savedInstanceState: Bundle?) {
		super.onCreate(savedInstanceState)
		window?.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
		window?.decorView?.systemUiVisibility =
			View.SYSTEM_UI_FLAG_FULLSCREEN or
				View.SYSTEM_UI_FLAG_HIDE_NAVIGATION or
				View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY or
				View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN or
				View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION or
				View.SYSTEM_UI_FLAG_LAYOUT_STABLE

		imageView = ImageView(context).apply {
			setBackgroundColor(Color.BLACK)
			scaleType = ImageView.ScaleType.FIT_XY
		}
		setContentView(imageView)

		pendingFrame?.let { frame ->
			pendingFrame = null
			updateFrame(frame)
		}
	}

	fun updateFrame(bytes: ByteArray): Boolean {
		if (!::imageView.isInitialized) {
			pendingFrame = bytes.copyOf()
			return true
		}
		val bitmap = BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
			?: return false
		val stale = previousBitmap
		previousBitmap = currentBitmap
		currentBitmap = bitmap
		imageView.setImageBitmap(bitmap)
		stale?.recycle()
		return true
	}

	fun releaseFrame() {
		pendingFrame = null
		if (::imageView.isInitialized) {
			imageView.setImageDrawable(null)
		}
		currentBitmap?.recycle()
		currentBitmap = null
		previousBitmap?.recycle()
		previousBitmap = null
	}
}
