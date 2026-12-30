# fitness_app (PulseFit AI)

[![CI & Deploy](https://github.com/joelaah/fitness_app/actions/workflows/deploy.yml/badge.svg)](https://github.com/joelaah/fitness_app/actions/workflows/deploy.yml)

Local-first Flutter Web/Mobile client (`Provider` + `flutter_bloc`) for **PulseFit AI** (comprising `fitness_app` Flutter client + [`fitness-rag-api`](https://github.com/joelaah/fitness-rag-api) FastAPI backend) and Supabase Postgres.

- Live web app: [https://joelaah.github.io/fitness_app/](https://joelaah.github.io/fitness_app/)
- Backend repo: [https://github.com/joelaah/fitness-rag-api](https://github.com/joelaah/fitness-rag-api)
- Deep notes: [MARKETPLACE_SECURITY_AND_TESTING.md](MARKETPLACE_SECURITY_AND_TESTING.md) · [STAGING_AND_PERFORMANCE_CASE_STUDY.md](STAGING_AND_PERFORMANCE_CASE_STUDY.md)

## Quickstart

```bash
flutter pub get
flutter run -d chrome --dart-define=RAG_API_URL=https://fitness-rag-api.onrender.com
flutter build web --release --base-href /fitness_app/
```

Requires Dart SDK `^3.8.1` (`pubspec.yaml`). For backend tests:

```bash
python -m pytest tests/ --ignore=tests/test_backend_payment_math_and_tamper.py -q
```

## Request & Data Flow

1. Client authenticates via Supabase anonymous auth (or falls back to local `SharedPreferences` storage).
2. Workout/chat calls go to `fitness-rag-api` with JWT auth, client sliding-window limits (`15` chat requests / `5 min`, `3s` chat cooldown, `10s` recommendation cooldown), and `500`-char input trimming/sanitization.
3. `fitness-rag-api` computes deterministic training stats in Python, runs Qdrant HNSW top-25 + Cohere `rerank-v3.5` top-3 retrieval, validates Gemini JSON output via Pydantic, and returns structured recommendations.
4. Cloud data syncs to Supabase Postgres scoped by `auth.uid()` RLS; the bundled `1,324`-exercise catalog (`assets/data/exercises.json`) loads locally in Dart.

## Security & Data Integrity

- **Postgres RLS & triggers (`fitness-rag-api/supabase_schema.sql` + `fitness_app/migrations/`):** `11` tables, `39` RLS policies, and `11` triggers combined (`5`/`17`/`0` in `fitness-rag-api/supabase_schema.sql`, plus `6`/`22`/`11` across `migrations/02_marketplace_payments_chat.sql`–`05_profile_body_metrics.sql`, including `BEFORE INSERT OR UPDATE` fee/status guards on marketplace and payment tables).
- **Dual-layer payment idempotency:** Single-instance `IdempotencyLockManager` plus Postgres `UNIQUE (idempotency_key)` (`23505`) collision replay; signature verification uses `hmac.compare_digest` and `/payments/verify` enforces `Depends(resolve_caller_id)` in `fitness-rag-api/payment_router.py`.
- **Client-side chat encryption (`lib/features/chat/services/crypto_service.dart`):** X25519 ECDH key agreement, HKDF-SHA256 derivation, and AES-256-GCM encryption (`96`-bit nonce, `128`-bit tag) so `chat_messages` stores ciphertext only.
- **Offline fallback:** Runs without signup via anonymous auth or local `SharedPreferences`; cold starts (`sessions_analyzed == 0`) return starter JSON without calling vector retrieval or the LLM.

## Known Limitations

- **Static E2EE keys (no forward secrecy):** `crypto_service.dart` stores static per-pair keys in plaintext `SharedPreferences`. Missing peer public keys fail closed with `MissingPeerPublicKeyException`; ephemeral ECDH ratcheting is not implemented.
- **Sandbox payment flow:** Razorpay Route transfers use placeholder `acc_trainer_<id[:12]>` IDs and Flutter opens `RazorpaySandboxDialog`; `payment_service.dart` returns `true` on mock fallback.
- **Mock-only Locust benchmark:** The saved Oct 2026 `500`-user / `676.17` RPS (`20,002` requests, `310 ms` p95) run targeted local in-memory `mock_supabase_server.py`, not live Supabase/Render. `GET /rest/v1/exercises` returned a 2-byte empty array (`[]`), and that historical script revision counted HTTP `404` RPC responses as successes. `staging/locust/locustfile.py` has been updated so only `2xx` responses count as success (no `"0.04% error rate"` headline claim is asserted until re-run against a live/seeded backend).
- **No cloud sync retry queue:** Failed Supabase writes log via `debugPrint` without a background retry queue.
- **Public repo excludes `supabase_schema.sql`:** Base `supabase_schema.sql` lives in `fitness-rag-api` while marketplace/nutrition migrations live in `fitness_app/migrations/`; one schema-file test skips in GitHub Actions CI for this reason.

## Verification

- **Executed Python CI ([`deploy.yml` run `52495977718`](https://github.com/joelaah/fitness_app/actions/runs/52495977718), 2026-12-29):** `199 passed, 1 skipped` (`python -m pytest tests/ --ignore=tests/test_backend_payment_math_and_tamper.py -v`). Updated workflow `.github/workflows/deploy.yml` now checks out public sibling `joelaah/fitness-rag-api` into `_rag_ci` so `tests/test_backend_payment_math_and_tamper.py` runs in CI without skipping.
- **Executed Python local run:** `200 passed, 8 warnings in 18.59s` (with `supabase_schema.sql` present).
- **Dart test suite (`test/`):** **`678 tests passed`** in CI run [`52495977718`](https://github.com/joelaah/fitness_app/actions/runs/52495977718) (`2026-12-29`): `667` pre-build (`test/` excluding `web_release_adversarial_test.dart`) + `11` post-build (`test/web_release_adversarial_test.dart`), across `59` test files containing `657` static `test()`/`testWidgets()` blocks (parameterized/looped cases account for the remaining `21`). Older run [`50813171295`](https://github.com/joelaah/fitness_app/actions/runs/50813171295) (`2026-12-21`) ran `677` passed (`1` test added since then).
- **Data attribution:** Exercise catalog sourced from [`hasaneyldrm/exercises-dataset`](https://github.com/hasaneyldrm/exercises-dataset) (MIT).
