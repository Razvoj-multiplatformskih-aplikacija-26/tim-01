package rs.raf.rma.device_guide_export

import android.graphics.Color
import android.graphics.Typeface
import android.graphics.pdf.PdfDocument
import android.text.Layout
import android.text.StaticLayout
import android.text.TextPaint
import java.io.OutputStream

internal data class GuideDocument(
    val title: String,
    val category: String,
    val description: String,
    val tips: List<String>,
    val fileName: String,
) {
    companion object {
        fun from(arguments: Any?): GuideDocument? {
            val values = arguments as? Map<*, *> ?: return null
            val title = values["title"] as? String ?: return null
            val category = values["category"] as? String ?: return null
            val description = values["description"] as? String ?: return null
            val rawTips = values["tips"] as? List<*> ?: return null
            if (title.isBlank() || title.length > 500 || category.length > 500 ||
                description.length > 20000 || rawTips.size > 30) return null
            if (rawTips.any { it !is String || it.length > 2000 }) return null
            val tips = rawTips.filterIsInstance<String>()
            val requestedName = (values["fileName"] as? String).orEmpty()
            val cleaned = requestedName.replace(Regex("[\\\\/:*?\"<>|\\p{Cntrl}]"), "-")
                .trim().take(100).ifBlank { "vodic-za-uredjaj.pdf" }
            val fileName = if (cleaned.endsWith(".pdf", ignoreCase = true)) cleaned else "$cleaned.pdf"
            return GuideDocument(title.trim(), category, description, tips, fileName)
        }
    }
}

/** Native, paginated A4 PDF generation. Runs away from the UI thread. */
internal object GuidePdfWriter {
    fun write(guide: GuideDocument, output: OutputStream) {
        val pdf = PdfDocument()
        val paint = TextPaint(TextPaint.ANTI_ALIAS_FLAG).apply {
            color = Color.rgb(32, 32, 32)
            typeface = Typeface.create("sans-serif", Typeface.NORMAL)
        }
        val margin = 44f
        var pageNumber = 0
        var page: PdfDocument.Page? = null
        var y = 64f

        fun finishPage() {
            val current = page ?: return
            val footer = TextPaint(paint).apply {
                textSize = 9f
                color = Color.DKGRAY
                typeface = Typeface.DEFAULT
            }
            current.canvas.drawText("StyleTech Srbija · Vodič za uređaj · $pageNumber", margin, 810f, footer)
            pdf.finishPage(current)
            page = null
        }

        fun newPage() {
            finishPage()
            pageNumber += 1
            page = pdf.startPage(PdfDocument.PageInfo.Builder(595, 842, pageNumber).create())
            page!!.canvas.drawColor(Color.WHITE)
            y = 64f
        }

        fun paragraph(text: String, size: Float = 12f, bold: Boolean = false, spaceAfter: Float = 12f) {
            if (text.isBlank()) return
            paint.textSize = size
            paint.typeface = Typeface.create("sans-serif", if (bold) Typeface.BOLD else Typeface.NORMAL)
            val layout = StaticLayout.Builder.obtain(text, 0, text.length, paint, 507)
                .setAlignment(Layout.Alignment.ALIGN_NORMAL)
                .setIncludePad(false)
                .build()
            val height = size * 1.45f
            for (line in 0 until layout.lineCount) {
                if (page == null || y + height > 780f) newPage()
                // Drawing the layout preserves shaping and Unicode characters;
                // clipping each line also lets a long paragraph cross pages.
                val canvas = page!!.canvas
                val top = layout.getLineTop(line).toFloat()
                val bottom = layout.getLineBottom(line).toFloat()
                canvas.save()
                canvas.clipRect(margin, y, 551f, y + (bottom - top))
                canvas.translate(margin, y - top)
                layout.draw(canvas)
                canvas.restore()
                y += height
            }
            y += spaceAfter
        }

        try {
            newPage()
            paragraph("Vodič za uređaj", size = 11f, spaceAfter = 16f)
            paragraph(guide.title, size = 23f, bold = true, spaceAfter = 18f)
            paragraph(guide.category, size = 13f, bold = true)
            paragraph(guide.description)
            if (guide.tips.any { it.isNotBlank() }) {
                paragraph("Saveti za korišćenje", size = 15f, bold = true)
                for (tip in guide.tips.filter { it.isNotBlank() }) paragraph("• $tip")
            }
            finishPage()
            pdf.writeTo(output)
            output.flush()
        } finally {
            finishPage()
            pdf.close()
        }
    }
}
