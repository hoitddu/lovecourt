const express = require('express');
const cors = require('cors');
const vision = require('@google-cloud/vision');
const sharp = require('sharp');

const app = express();
const PORT = process.env.PORT || 8080;

// Minimum dimension for reliable OCR. Images smaller than this get upscaled.
const MIN_OCR_DIMENSION = 1200;

// CORS – allow Flutter Web dev server origins.
app.use(
  cors({
    origin: [
      'http://localhost:8080',
      'http://localhost:3000',
      'http://localhost:5000',
      /^http:\/\/localhost:\d+$/,
    ],
  }),
);

// Parse JSON bodies up to 10 MB (upscaled images can be larger).
app.use(express.json({ limit: '10mb' }));

// Google Cloud Vision client.
const client = new vision.ImageAnnotatorClient();

/**
 * Upscale image if too small for reliable OCR.
 * Returns { base64, scale } where scale is the multiplier applied.
 */
async function ensureMinResolution(base64Input) {
  const buffer = Buffer.from(base64Input, 'base64');
  const metadata = await sharp(buffer).metadata();
  const { width, height } = metadata;

  if (!width || !height) {
    return { base64: base64Input, scale: 1 };
  }

  const minDim = Math.min(width, height);
  if (minDim >= MIN_OCR_DIMENSION) {
    console.log(`[OCR] image ${width}x${height} – no upscale needed`);
    return { base64: base64Input, scale: 1 };
  }

  // Scale so the smaller dimension reaches MIN_OCR_DIMENSION.
  const scale = Math.ceil(MIN_OCR_DIMENSION / minDim);
  const newWidth = width * scale;
  const newHeight = height * scale;

  console.log(
    `[OCR] upscaling ${width}x${height} → ${newWidth}x${newHeight} (${scale}x)`,
  );

  const upscaled = await sharp(buffer)
    .resize(newWidth, newHeight, { kernel: sharp.kernel.lanczos3 })
    .png()
    .toBuffer();

  return { base64: upscaled.toString('base64'), scale };
}

/**
 * Scale bounding box coordinates back to original image size.
 */
function scaleLines(lines, scale) {
  if (scale === 1) return lines;
  return lines.map((l) => ({
    text: l.text,
    xMin: Math.round(l.xMin / scale),
    xMax: Math.round(l.xMax / scale),
    yMin: Math.round(l.yMin / scale),
    yMax: Math.round(l.yMax / scale),
  }));
}

/**
 * Extract reading-order lines with bounding boxes from Vision API response.
 */
function extractLines(fullTextAnnotation) {
  const lines = [];

  if (!fullTextAnnotation || !fullTextAnnotation.pages) {
    return lines;
  }

  for (const page of fullTextAnnotation.pages) {
    for (const block of page.blocks || []) {
      for (const paragraph of block.paragraphs || []) {
        // Build line text from words, grouping by approximate Y position.
        const words = paragraph.words || [];
        if (words.length === 0) continue;

        // Each word -> { text, box }
        const wordItems = words.map((w) => {
          const text = (w.symbols || []).map((s) => s.text || '').join('');
          const vertices = (w.boundingBox && w.boundingBox.vertices) || [];
          const xs = vertices.map((v) => v.x || 0);
          const ys = vertices.map((v) => v.y || 0);
          return {
            text,
            xMin: Math.min(...xs),
            xMax: Math.max(...xs),
            yMin: Math.min(...ys),
            yMax: Math.max(...ys),
          };
        });

        // Group words into lines by Y overlap.
        const lineGroups = [];
        let currentLine = [wordItems[0]];

        for (let i = 1; i < wordItems.length; i++) {
          const prev = currentLine[currentLine.length - 1];
          const curr = wordItems[i];

          // Words on same line if their Y ranges overlap significantly.
          const overlapY =
            Math.min(prev.yMax, curr.yMax) - Math.max(prev.yMin, curr.yMin);
          const minHeight = Math.min(
            prev.yMax - prev.yMin,
            curr.yMax - curr.yMin,
          );

          if (minHeight > 0 && overlapY / minHeight >= 0.4) {
            currentLine.push(curr);
          } else {
            lineGroups.push(currentLine);
            currentLine = [curr];
          }
        }
        lineGroups.push(currentLine);

        // Convert each line group to a single line entry.
        // Do NOT filter by text length – even single-char lines (e.g. "넹") are valid.
        for (const group of lineGroups) {
          const text = group.map((w) => w.text).join(' ');
          const xMin = Math.min(...group.map((w) => w.xMin));
          const xMax = Math.max(...group.map((w) => w.xMax));
          const yMin = Math.min(...group.map((w) => w.yMin));
          const yMax = Math.max(...group.map((w) => w.yMax));

          // Keep every non-empty line regardless of length.
          if (text.trim().length > 0) {
            lines.push({ text: text.trim(), xMin, xMax, yMin, yMax });
          }
        }
      }
    }
  }

  // Sort by Y then X (reading order).
  lines.sort((a, b) => a.yMin - b.yMin || a.xMin - b.xMin);
  return lines;
}

/**
 * Get image dimensions from Vision API fullTextAnnotation.
 */
function getImageSize(fullTextAnnotation) {
  let width = 0;
  let height = 0;
  if (fullTextAnnotation && fullTextAnnotation.pages) {
    const page = fullTextAnnotation.pages[0];
    if (page) {
      width = page.width || 0;
      height = page.height || 0;
    }
  }
  return { width, height };
}

app.post('/ocr', async (req, res) => {
  try {
    const { imageBase64 } = req.body;

    if (!imageBase64 || typeof imageBase64 !== 'string') {
      return res.status(400).json({ error: 'Missing imageBase64 field.' });
    }

    const sizeKB = Math.round((imageBase64.length * 3) / 4 / 1024);
    console.log(`[OCR] request received – ~${sizeKB} KB`);

    // Upscale small images for better OCR detection of small text.
    const { base64: ocrBase64, scale } =
      await ensureMinResolution(imageBase64);

    const request = {
      image: { content: ocrBase64 },
      imageContext: {
        languageHints: ['ko', 'en'],
      },
    };

    // Use DOCUMENT_TEXT_DETECTION for better dense-text recognition (chat UIs).
    const [result] = await client.documentTextDetection(request);
    const detections = result.textAnnotations;
    const fullTextAnnotation = result.fullTextAnnotation;

    // Full concatenated text (kept for fallback).
    const text =
      detections && detections.length > 0
        ? detections[0].description || ''
        : '';

    // Structured lines with bounding boxes.
    let lines = extractLines(fullTextAnnotation);
    const upscaledSize = getImageSize(fullTextAnnotation);

    // Scale coordinates back to original image dimensions.
    lines = scaleLines(lines, scale);
    const width = Math.round(upscaledSize.width / scale);
    const height = Math.round(upscaledSize.height / scale);

    console.log(
      `[OCR] response – text length=${text.length}, lines=${lines.length}, image=${width}x${height} (scale=${scale}x)`,
    );

    // Debug: log each extracted line for troubleshooting.
    for (let i = 0; i < lines.length; i++) {
      const l = lines[i];
      console.log(
        `  [LINE ${i}] "${l.text}" x=[${l.xMin},${l.xMax}] y=[${l.yMin},${l.yMax}]`,
      );
    }

    return res.json({ text, lines, width, height });
  } catch (err) {
    console.error('[OCR] error:', err.message);
    return res.status(500).json({ error: 'OCR processing failed.' });
  }
});

app.get('/health', (_req, res) => {
  res.json({ status: 'ok' });
});

app.listen(PORT, () => {
  console.log(`[OCR Backend] listening on port ${PORT}`);
});
