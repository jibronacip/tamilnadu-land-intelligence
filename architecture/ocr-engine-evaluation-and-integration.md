# OCR Engine Evaluation and Integration

Status: adapter contract implemented; production OCR engine not selected
Date: 3 December 2026
Scope: Flutter Android and iOS, Tamil Nadu land-record documents

## 1. Decision

Do not bind the product to one OCR vendor or Flutter plugin yet.

The first integration boundary is a page-level OCR adapter. It accepts one rendered page and returns exact text regions, confidence when available, engine/model provenance and normalized source-page polygons. It does not decide whether a field is legally correct.

The app must keep the original document immutable. OCR output is a derivative. User corrections are separate review events.

## 2. Candidate review

### Tesseract Flutter plugin

The current `tesseract_ocr` package documentation describes Tesseract on Android and iOS, configurable language data, and Apple Vision as an iOS option. Tamil trained data must be supplied as an app asset. The current iOS setup instructions require adding a separate `libtesseract.xcframework` and custom CocoaPods entries. Its documented Dart example returns a text string, not source polygons.

Implications:
- Tesseract remains a useful offline benchmark baseline.
- The iOS native setup and model packaging need an isolated CI spike.
- Plain text output is insufficient for evidence overlays unless a separate box-level API is integrated.
- Tamil and English trained data must be versioned and license-reviewed.

Reference: https://pub.dev/packages/tesseract_ocr

### PaddleOCR PP-OCRv5

PaddleOCR publishes a dedicated `ta_PP-OCRv5_mobile_rec` Tamil-English recognition model. The published vendor score is not a Tamil Nadu land-record benchmark and must not become a product accuracy claim.

The community Flutter PP-OCRv5 integration documents Android arm64 and iOS arm64 device support, polygon coordinates and confidence. It requires local model and dictionary files. Its current iOS Apple Silicon simulator support is limited because the referenced OpenCV framework lacks an arm64 simulator slice. The project is independent, not an official PaddlePaddle Flutter package.

Implications:
- Strong candidate for the primary on-device printed Tamil/English benchmark.
- Requires supply-chain, license, native-build, model checksum and real-device review.
- Simulator CI must be designed around the plugin's architecture limits.
- Do not assume PP-OCRv6 or another model family is drop-in compatible.

References:
- https://github.com/mencomao/flutter-paddle-ocr
- https://www.paddleocr.ai/main/en/version3.x/algorithm/PP-OCRv5/PP-OCRv5_multi_languages.html

### Google ML Kit

Google's Text Recognition v2 documentation identifies Chinese, Devanagari, Japanese and Korean script support. Tamil is not listed as a dedicated supported script in that documented set. Do not select it as the Tamil OCR engine based on generic multilingual claims.

Reference: https://developers.google.com/ml-kit/vision/text-recognition/v2/languages

## 3. Benchmark plan

Run the same held-out corpus through candidate engines and human gold transcription. Split by source document/template, not by random crops from the same page.

Measure separately:
- printed Tamil, printed English and mixed script
- handwritten Tamil and handwritten English numerals
- survey/subdivision exact match
- extent expression exact match and unit classification
- Tamil name character error and grapheme-aware error
- line/region detection recall and polygon IoU
- confidence calibration and false acceptance
- page runtime, memory, battery impact and model footprint
- cold-start and model installation failures
- Android and iOS device parity

The current synthetic benchmark corpus and 120-page OCR fixture corpus remain the initial test material. Add real documents only under a reviewed consent, privacy and retention process.

## 4. Adapter contract

Implemented in Flutter:
- `OcrEngine` accepts a source artifact, page metadata and private rendered-page path.
- `OcrPageResult` records artifact ID, 1-based page number, source dimensions/unit, coordinate-frame version, engine/model/preprocessing metadata and recognition timestamp.
- Each `OcrTextRegion` preserves exact raw text, optional confidence/language and a polygon.
- Polygons use normalized top-left coordinates against the unrotated source page.
- The processor rejects mismatched artifact/page references, dimensions, coordinate-frame versions, duplicate region IDs, empty regions and out-of-page geometry.
- Native adapters must convert pixel coordinates to this contract before returning.
- The private page path and OCR text must never enter logs or analytics.

No OCR engine is invoked by the app yet. No document is uploaded to a cloud OCR provider.

## 5. Next integration gates

1. Add a bounded PDF/image page renderer with source dimensions and rotation metadata.
2. Build an isolated PP-OCRv5 Tamil/English native-build spike for Android and iOS.
3. Confirm exact model URLs, checksums, licenses, storage and update strategy.
4. Benchmark against Tesseract Tamil best/fast on the same fixtures.
5. Test iOS physical-device build and simulator limitations before choosing CI targets.
6. Persist OCR derivatives and source polygons with immutable parent linkage.
7. Convert selected text regions into candidate fields without overwriting raw text.
8. Implement human review and evidence overlays only after geometry mapping tests pass.

## 6. Safety

OCR output is an observation, not a verified government record. A high OCR confidence score does not prove a survey number, extent, name, signature, authenticity or title. Critical fields remain pending human review until a separately evaluated field-extraction and review workflow is in place.
