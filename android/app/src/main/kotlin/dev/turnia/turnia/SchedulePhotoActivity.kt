package dev.turnia.turnia

import android.app.Activity
import android.content.ClipData
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ColorMatrix
import android.graphics.ColorMatrixColorFilter
import android.graphics.Paint
import android.net.Uri
import android.os.Bundle
import android.provider.MediaStore
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.content.FileProvider
import com.canhub.cropper.CropImageView
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import java.io.File

/** Private, ephemeral images. Only the user-selected crop is passed to ML Kit. */
class SchedulePhotoActivity : Activity() {
    private lateinit var crop: CropImageView
    private lateinit var status: TextView
    private var cameraFile: File? = null
    private var busy = false
    private var started = false
    private val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
    override fun onCreate(saved: Bundle?) {
        super.onCreate(saved)
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        val systemDark = resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
        val dark = intent.getBooleanExtra("dark", systemDark)
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(20, 28, 20, 20)
            setBackgroundColor(Color.parseColor(if (dark) "#102A2B" else "#EEF7F5"))
            fitsSystemWindows = true
        }
        status = TextView(this).apply {
            text = "Recorta solo tu fila o sección. Excluye datos de pacientes y de otras personas. Amplía con dos dedos."
            setTextColor(Color.parseColor(if (dark) "#EDF9F6" else "#143C3A"))
            textSize = 16f
        }
        root.addView(status)
        crop = CropImageView(this).apply { guidelines = CropImageView.Guidelines.ON }
        root.addView(crop, LinearLayout.LayoutParams(-1, 0, 1f))
        fun button(title: String, action: () -> Unit) {
            root.addView(Button(this).apply { text = title; setOnClickListener { if (!busy) action() } })
        }
        button("Rotar 90°") { crop.rotateImage(90) }
        button("Ajustar contraste del recorte") {
            val bitmap = crop.getCroppedImage(3200, 3200) ?: return@button
            val adjusted = Bitmap.createBitmap(bitmap.width, bitmap.height, Bitmap.Config.ARGB_8888)
            val matrix = ColorMatrix(floatArrayOf(1.3f,0f,0f,0f,-30f, 0f,1.3f,0f,0f,-30f, 0f,0f,1.3f,0f,-30f, 0f,0f,0f,1f,0f))
            Canvas(adjusted).drawBitmap(bitmap, 0f, 0f, Paint().apply { colorFilter = ColorMatrixColorFilter(matrix) })
            crop.setImageBitmap(adjusted)
            status.text = "Contraste ajustado. Puedes volver a recortar y rotar antes de reconocer."
        }
        button("Reconocer este recorte sin conexión") { recognize() }
        button("Cancelar") { finish() }
        setContentView(root)
        crop.setOnSetImageUriCompleteListener { _, _, error -> if (error != null) fail("No se pudo leer la imagen. Selecciona otro archivo.") }
        started = saved?.getBoolean("started") ?: false
        cameraFile = saved?.getString("camera")?.let { File(it) }
        if (!started) { started = true; select() }
        else if (saved?.getBoolean("loaded") == true) {
            // Do not silently restore a discarded crop containing someone else's data.
            fail("La importación se interrumpió. Vuelve a seleccionar y recortar la imagen.")
        }
    }
    private var loaded = false
    private fun select() {
        try {
            val source = intent.getStringExtra("source")
            if (source == "camera") {
                val folder = File(cacheDir, "schedule_import").apply { mkdirs() }
                folder.listFiles()?.forEach { it.delete() }
                cameraFile = File.createTempFile("capture-", ".jpg", folder)
                val uri = FileProvider.getUriForFile(this, "$packageName.imports", cameraFile!!)
                startActivityForResult(Intent(MediaStore.ACTION_IMAGE_CAPTURE).apply {
                    putExtra(MediaStore.EXTRA_OUTPUT, uri)
                    clipData = ClipData.newRawUri("Fotografía de horario", uri)
                    addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }, 1)
            } else {
                val pick = if (source == "gallery") Intent(Intent.ACTION_GET_CONTENT) else Intent(Intent.ACTION_OPEN_DOCUMENT)
                startActivityForResult(pick.apply { type = "image/*"; addCategory(Intent.CATEGORY_OPENABLE) }, 2)
            }
        } catch (_: Exception) { fail("No se pudo abrir la cámara o el selector de imágenes de este dispositivo.") }
    }
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (resultCode != RESULT_OK) { finish(); return }
        val uri = if (requestCode == 1) cameraFile?.let { Uri.fromFile(it) } else data?.data
        if (uri == null) { fail("El selector no devolvió una imagen."); return }
        loaded = true
        crop.setImageUriAsync(uri)
    }
    private fun recognize() {
        val bitmap = try { crop.getCroppedImage(3200, 3200) } catch (_: Exception) { null }
        if (bitmap == null) { status.text = "Espera a que cargue la imagen o selecciona otra."; return }
        busy = true
        status.text = "Reconociendo localmente…"
        recognizer.process(InputImage.fromBitmap(bitmap, 0)).addOnSuccessListener { text ->
            if (!isFinishing) {
                setResult(RESULT_OK, Intent().putExtra("text", text.text.take(50000)))
                finish()
            }
        }.addOnFailureListener { if (!isFinishing) { busy = false; status.text = "No se pudo reconocer el recorte. Ajusta la fotografía o introduce el horario manualmente." } }
    }
    private fun fail(message: String) { setResult(RESULT_CANCELED, Intent().putExtra("error", message)); finish() }
    override fun onSaveInstanceState(out: Bundle) {
        out.putBoolean("started", started); out.putBoolean("loaded", loaded); out.putString("camera", cameraFile?.absolutePath)
        super.onSaveInstanceState(out)
    }
    override fun onDestroy() {
        recognizer.close()
        if (isFinishing) cameraFile?.delete()
        super.onDestroy()
    }
}
