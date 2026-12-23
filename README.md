# BloomCheck MVP (Flutter Provider + MVC + Node.js Express Backend)

Audit uploaded exam question papers against **Bloom's Revised Taxonomy (L1–L6)** and enhance weak or lower-order questions in one tap.

## Architecture

```
bloomcheck/
├── backend/                  # Node.js + Express REST API (MVC)
│   └── src/
│       ├── config/           # Bloom's levels, measurable & weak verbs, exam blueprints
│       ├── models/           # paperStore.js (seeded CS301, AI204, DS102 papers)
│       ├── services/         # bloomAnalyzer.js, aiService.js (Gemini + fallback), paperParser.js
│       ├── controllers/      # paperController.js
│       ├── routes/           # paperRoutes.js (multer upload, audit, enhance, export)
│       └── server.js
└── mobile/                   # Flutter app (MVC + Provider)
    └── lib/
        ├── core/             # theme.dart, api_config.dart
        ├── models/           # bloom_level.dart, question.dart, question_paper.dart
        ├── services/         # api_service.dart, demo_data.dart (offline fallback)
        ├── controllers/      # paper_controller.dart, enhance_controller.dart (ChangeNotifier)
        └── views/
            ├── screens/      # upload_screen, audit_screen, enhance_screen, export_screen
            └── widgets/      # bloom_badge, alignment_ring, balance_bar_chart, highlighted_text
```

## 1. Run the Backend

```bash
cd backend
cp .env.example .env      # Optional: add GEMINI_API_KEY for Vision OCR + AI rewrites
npm install               # or: bun install
npm start                 # Listening on http://localhost:8080
```

Without `GEMINI_API_KEY`, the backend automatically runs using its built-in **Bloom's Taxonomy rule engine** so every feature works locally right away. With `GEMINI_API_KEY` set, image/PDF uploads use Gemini multimodal OCR and question upgrades use Gemini structured JSON rewrites.

### Key API Endpoints
| Method | Endpoint | Purpose |
| --- | --- | --- |
| `GET` | `/health` | Health check + active AI mode (`gemini` or `rule_engine`) |
| `GET` | `/api/taxonomy` | L1–L6 definitions & exam blueprint presets |
| `GET` | `/api/papers` | List audited/draft papers |
| `GET` | `/api/papers/:id` | Full paper with questions & Bloom's metrics |
| `POST` | `/api/papers/upload` | Upload multipart file (`file`) or JSON `rawText` to audit |
| `POST` | `/api/questions/enhance` | Generate Before/After upgrade + CO tag + marking rubric |
| `PATCH` | `/api/papers/:id/questions/:qid` | Accept/edit enhanced question & recompute alignment score |
| `POST` | `/api/papers/:id/submit` | Submit finalized paper to HOD |
| `GET` | `/api/papers/:id/export?format=markdown` | Export compliance summary, rubric, & CO-PO report |

Run backend tests:
```bash
cd backend && npm test
```

## 2. Run the Flutter Mobile App

```bash
cd mobile
flutter pub get
flutter run                                                # Android emulator hits 10.0.2.2:8080
# or override the API host for a physical device:
flutter run --dart-define=API_BASE_URL=http://<YOUR_LAN_IP>:8080
```

If the backend server isn't running yet, the Flutter app gracefully falls back to seeded demo data so you can explore the full 4-step UI flow immediately.

Run Flutter analysis & tests:
```bash
cd mobile
flutter analyze
flutter test
```
