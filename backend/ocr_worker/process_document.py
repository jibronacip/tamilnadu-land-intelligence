#!/usr/bin/env python3
"""Bounded local PDF/image rendering and Tamil-English PaddleOCR inference."""
import argparse
import json
import math
import os
import sys
from pathlib import Path

MAX_SOURCE = 50 * 1024 * 1024
MAX_PAGES = 100
MAX_PAGE_PIXELS = 8_000_000
MAX_TOTAL_PIXELS = 100_000_000
MAX_SIDE = 4096
MAX_REGIONS = 5000


def render_pages(source, media_type, output, dpi, max_pages, max_side, max_page_pixels, max_total_pixels):
    rendered = []
    total_pixels = 0

    def save_page(number, image, width, height, unit, rotation):
        nonlocal total_pixels
        pixels = image.width * image.height
        total_pixels += pixels
        if pixels > max_page_pixels or total_pixels > max_total_pixels or max(image.size) > max_side:
            raise ValueError("OCR_RENDER_BUDGET_EXCEEDED")
        image_path = output / f"page-{number:04d}.jpg"
        image.save(image_path, format="JPEG", quality=90, optimize=True)
        thumbnail = image.copy()
        thumbnail.thumbnail((480, 480))
        thumbnail_path = output / f"page-{number:04d}-thumb.jpg"
        thumbnail.save(thumbnail_path, format="JPEG", quality=68, optimize=True)
        rendered.append({
            "pageNumber": number, "width": width, "height": height,
            "dimensionUnit": unit, "intrinsicRotation": rotation,
            "imagePath": str(image_path), "thumbnailPath": str(thumbnail_path),
            "renderWidth": image.width, "renderHeight": image.height,
        })

    if media_type == "application/pdf":
        import pypdfium2 as pdfium
        document = pdfium.PdfDocument(str(source))
        try:
            if not 1 <= len(document) <= max_pages:
                raise ValueError("OCR_PAGE_LIMIT_EXCEEDED")
            for index in range(len(document)):
                page = document[index]
                try:
                    width, height = page.get_size()
                    if not all(math.isfinite(v) and v > 0 for v in (width, height)):
                        raise ValueError("OCR_INVALID_PAGE_DIMENSIONS")
                    scale = min(dpi / 72, max_side / max(width, height),
                                math.sqrt(max_page_pixels / (width * height)))
                    estimated = max(1, round(width * scale)) * max(1, round(height * scale))
                    if total_pixels + estimated > max_total_pixels:
                        raise ValueError("OCR_RENDER_BUDGET_EXCEEDED")
                    bitmap = page.render(scale=scale, rotation=0)
                    try:
                        image = bitmap.to_pil().convert("RGB")
                        save_page(index + 1, image, float(width), float(height), "pdf_point", 0)
                    finally:
                        bitmap.close()
                finally:
                    page.close()
        finally:
            document.close()
    else:
        from PIL import Image, ImageOps
        with Image.open(source) as opened:
            if opened.width < 1 or opened.height < 1:
                raise ValueError("OCR_INVALID_PAGE_DIMENSIONS")
            if opened.width * opened.height > max_page_pixels:
                raise ValueError("OCR_RENDER_BUDGET_EXCEEDED")
            opened.verify()
        with Image.open(source) as opened:
            image = ImageOps.exif_transpose(opened).convert("RGB")
        width, height = image.size
        if width < 1 or height < 1:
            raise ValueError("OCR_INVALID_PAGE_DIMENSIONS")
        if max(width, height) > max_side:
            scale = max_side / max(width, height)
            image = image.resize((max(1, round(width * scale)), max(1, round(height * scale))))
        save_page(1, image, float(width), float(height), "pixel", 0)
    return rendered


def detect_language(text):
    tamil = sum(1 for char in text if 0x0B80 <= ord(char) <= 0x0BFF)
    latin = sum(1 for char in text if ("A" <= char <= "Z") or ("a" <= char <= "z"))
    if tamil:
        return "ta"
    if latin:
        return "en"
    return None


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", required=True, type=Path)
    parser.add_argument("--media-type", required=True, choices=("application/pdf", "image/jpeg", "image/png"))
    parser.add_argument("--output-dir", required=True, type=Path)
    parser.add_argument("--dpi", type=int, default=200)
    parser.add_argument("--max-pages", type=int, default=100)
    parser.add_argument("--max-side", type=int, default=4096)
    parser.add_argument("--max-page-pixels", type=int, default=8_000_000)
    parser.add_argument("--max-total-pixels", type=int, default=100_000_000)
    parser.add_argument("--cpu-threads", type=int, default=4)
    args = parser.parse_args()
    if not args.input.is_file() or not 1 <= args.input.stat().st_size <= MAX_SOURCE:
        raise ValueError("OCR_SOURCE_SIZE_INVALID")
    if not 72 <= args.dpi <= 300 or not 1 <= args.max_pages <= MAX_PAGES:
        raise ValueError("OCR_PROCESSING_LIMIT_INVALID")
    if not 512 <= args.max_side <= MAX_SIDE or not 1_000_000 <= args.max_page_pixels <= MAX_PAGE_PIXELS:
        raise ValueError("OCR_PROCESSING_LIMIT_INVALID")
    if not args.max_page_pixels <= args.max_total_pixels <= MAX_TOTAL_PIXELS:
        raise ValueError("OCR_PROCESSING_LIMIT_INVALID")
    if not 1 <= args.cpu_threads <= 16:
        raise ValueError("OCR_CPU_THREADS_INVALID")

    args.output_dir.mkdir(parents=True, exist_ok=True, mode=0o700)
    os.chmod(args.output_dir, 0o700)
    pages = render_pages(args.input, args.media_type, args.output_dir, args.dpi,
                         args.max_pages, args.max_side, args.max_page_pixels, args.max_total_pixels)

    from paddleocr import PaddleOCR
    engine = PaddleOCR(
        lang="ta", ocr_version="PP-OCRv5",
        use_doc_orientation_classify=False,
        use_doc_unwarping=False,
        use_textline_orientation=False,
        cpu_threads=args.cpu_threads,
    )
    output_pages = []
    region_count = 0
    for page in pages:
        predictions = engine.predict(input=page["imagePath"])
        result = predictions[0].json if predictions else {}
        raw = result.get("res", result) if isinstance(result, dict) else {}
        texts = raw.get("rec_texts", []) or []
        scores = raw.get("rec_scores", []) or []
        polygons = raw.get("rec_polys", []) or []
        regions = []
        for text, score, polygon in zip(texts, scores, polygons):
            if not isinstance(text, str) or not text.strip():
                continue
            points = [[float(p[0]), float(p[1])] for p in polygon]
            if len(points) < 4:
                continue
            left = max(0.0, min(1.0, min(p[0] for p in points) / page["renderWidth"]))
            top = max(0.0, min(1.0, min(p[1] for p in points) / page["renderHeight"]))
            right = max(left, min(1.0, max(p[0] for p in points) / page["renderWidth"]))
            bottom = max(top, min(1.0, max(p[1] for p in points) / page["renderHeight"]))
            if right <= left or bottom <= top:
                continue
            confidence = float(score)
            regions.append({
                "rawText": text, "languageCode": detect_language(text),
                "confidence": confidence if math.isfinite(confidence) else None,
                "left": left, "top": top, "width": right-left, "height": bottom-top,
            })
            region_count += 1
            if region_count > MAX_REGIONS:
                raise ValueError("OCR_REGION_LIMIT_EXCEEDED")
        output_pages.append({
            **{k: v for k, v in page.items() if k not in ("imagePath", "thumbnailPath", "renderWidth", "renderHeight")},
            "imagePath": page["imagePath"], "thumbnailPath": page["thumbnailPath"],
            "regions": regions,
        })

    payload = {
        "status": "succeeded" if region_count else "partial",
        "engine": {"name": "paddleocr-pp-ocrv5", "version": "3.7.0"},
        "configuration": {
            "recognitionLanguage": "ta", "supportedMixedLanguage": ["ta", "en"],
            "renderDpi": args.dpi, "maxPages": args.max_pages,
            "maxPagePixels": args.max_page_pixels, "maxTotalPixels": args.max_total_pixels,
            "coordinateFrameVersion": "normalized-top-left-unrotated-v1",
        },
        "languages": ["ta", "en"], "pages": output_pages,
    }
    result_path = args.output_dir / "result.json"
    result_path.write_text(json.dumps(payload, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    os.chmod(result_path, 0o600)


if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        message = str(error)
        code = message if message.isupper() and message.replace("_", "").isalnum() else "OCR_PROCESSING_FAILED"
        print(f"TLI_OCR_ERROR:{code}", file=sys.stderr)
        sys.exit(2)
