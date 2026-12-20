# 🏋️ PulseFit AI – RAG-Powered Fitness Intelligence & Workout Copilot

[![Live Demo](https://img.shields.io/badge/Live_Demo-PulseFit_Web-0284c7?style=for-the-badge&logo=googlechrome&logoColor=white)](https://joelaah.github.io/fitness_app/)
[![Portfolio](https://img.shields.io/badge/Portfolio-Live_Case_Study-8B5CF6?style=for-the-badge&logo=safari&logoColor=white)](https://joelaah.github.io/project-pulsefit.html)
[![Security Audit](https://img.shields.io/badge/Security_Audit-39_RLS_Policies_%26_HMAC-brightgreen?style=for-the-badge&logo=shield&logoColor=white)](MARKETPLACE_SECURITY_AND_TESTING.md)
[![Automated Tests](https://img.shields.io/badge/Tests-677_Dart_%7C_108_RAG_%7C_199_Pytest-blue?style=for-the-badge&logo=pytest&logoColor=white)](#5-verified-test-results-across-the-ecosystem)
[![Load Tested](https://img.shields.io/badge/Locust_Mock_Staging-500_Users_%7C_676.17_RPS-orange?style=for-the-badge&logo=locust&logoColor=white)](STAGING_AND_PERFORMANCE_CASE_STUDY.md)
[![Payments](https://img.shields.io/badge/Payments-Razorpay_Route_Split-528FF0?style=for-the-badge&logo=razorpay&logoColor=white)](MARKETPLACE_SECURITY_AND_TESTING.md)
[![E2EE Chat](https://img.shields.io/badge/E2EE_Chat-X25519_%2B_AES--256--GCM-20BA68?style=for-the-badge&logo=signal&logoColor=white)](MARKETPLACE_SECURITY_AND_TESTING.md)

PulseFit AI is a full-stack fitness tracking and intelligent coaching application. It pairs a **Flutter Web / Mobile** interface (`Provider` + `flutter_bloc` hybrid state) with a **Two-Stage Retrieval-Augmented Generation (RAG)** copilot, a **Personal Trainer Marketplace** with **Razorpay Route Split Payments** (sandbox checkout flow), and **X25519 + AES-256-GCM End-to-End Encrypted Chat**.

<p align="center">
  <img src="assets/demo.gif" alt="PulseFit AI Live Product Tour & AI Copilot Demo" width="100%" style="border-radius: 12px; box-shadow: 0 8px 30px rgba(0,0,0,0.3);" />
</p>

---

## 🔗 Live Deployments & Essential Links

- 🌐 **Live Web Application (PulseFit AI):** [https://joelaah.github.io/fitness_app/](https://joelaah.github.io/fitness_app/)
- 🛡️ **Marketplace, Split Payments & E2EE Chat Deep Dive:** [MARKETPLACE_SECURITY_AND_TESTING.md](MARKETPLACE_SECURITY_AND_TESTING.md)
- 📊 **Staging, Concurrency & Load Testing Case Study:** [STAGING_AND_PERFORMANCE_CASE_STUDY.md](STAGING_AND_PERFORMANCE_CASE_STUDY.md)
- 💼 **Interactive Case Study & Resume:** [https://joelaah.github.io/project-pulsefit.html](https://joelaah.github.io/project-pulsefit.html)
- ⚡ **Live RAG Backend API (Render.com):** [https://fitness-rag-api.onrender.com](https://fitness-rag-api.onrender.com)
- 📖 **Swagger / OpenAPI Documentation:** [https://fitness-rag-api.onrender.com/docs](https://fitness-rag-api.onrender.com/docs)
- 📁 **Backend Source Repository:** [https://github.com/joelaah/fitness-rag-api](https://github.com/joelaah/fitness-rag-api)

---

## 🏛️ System Architecture

```mermaid
graph TD
    Client["📱 Flutter Client (Web & Mobile)"] -->|"POST /recommend (JWT Auth)"| API["⚡ FastAPI Backend (Render)"]
    
    subgraph "Deterministic Math Layer"
        API --> Calc["📐 Deterministic Fitness Math<br/>(Tonnage, 6-Group Balance, 1RM, Overload)"]
    end

    subgraph "Two-Stage RAG Pipeline"
        API -->|"Asymmetric Query Embedding<br/>(Google GenAI gemini-embedding-2)"| Embed["768-dim Vector Projection"]
        Embed -->|"Cosine HNSW Search (Top 25)"| Qdrant[("🧠 Qdrant Cloud Cluster")]
        Qdrant -->|"Raw Biomechanics Candidates"| Cohere["🎯 Cohere Cross-Encoder<br/>(rerank-v3.5)"]
        Cohere -->|"Top 3 Reranked Chunks (Qdrant fallback on error)"| Prompt["📝 Context Synthesis Prompt"]
    end

    Calc --> Prompt
    Prompt -->|"Structured JSON Schema (temp=0.2)"| LLM["🤖 Gemini 2.5 Flash"]
    LLM -->|"Pydantic Verified Schema"| API
    API -->|"Recommendation Response"| Client
    Client -->|"Local Persistence Cache"| Cache[("💾 SharedPreferences")]
```

---

## 🛡️ Network Safety, Rate Limiting & Resilience

PulseFit AI implements end-to-end network safety across both the Flutter client and the FastAPI backend:

### 1. Client-Side Protection & UX Safeguards (`rag_recommendation_service.dart`)
- **Sliding-Window Rate Limiting**: Chat messaging is capped at a maximum of **15 requests per 5 minutes**, with a **3-second cooldown** between consecutive requests.
- **Recommendation Cooldown**: A strict **10-second cooldown** prevents redundant recommendation generation and unnecessary server load.
- **Input Sanitization**: User messages are trimmed, sanitized against ASCII control characters, and capped at **500 characters** to protect against prompt injection and payload bloating.
- **Cold-Start Auto-Retry**: Automatically sends a fire-and-forget warm-up ping on service instantiation to wake up Render.com free-tier instances (`rag_recommendation_service.dart:125-138`). Uses `_maxRetries = 1` with a `1s` retry delay (`ResilientNetworkClient.calculateDelay(1)`) and a `7s` request timeout (`_requestTimeout = Duration(seconds: 7)`). Note: cold starts (`sessions_analyzed == 0`) also return a hardcoded starter JSON response without calling `retrieve()` or `generate_answer()`.
- **Graceful 429 Handling**: Rate limit violations and server 429 responses trigger informative in-chat feedback rather than app crashes or infinite loading states.

### 2. Server-Side Protection & API Defense (`api.py`)
- **Single-Instance In-Memory Sliding-Window Rate Limiter** (`SlidingWindowRateLimiter`, suited to the single `uvicorn api:app` worker on Render Free):
  - `/chat`: Capped at **20 requests per minute** per client IP / user.
  - `/recommend`: Capped at **10 requests per minute** per client IP / user.
  - Global IP Limit: **60 requests per minute** across all endpoints.
  - Returns standard **HTTP 429 Too Many Requests** with `Retry-After` header.
- **Payload Size Guard (HTTP 413)**: Request bodies exceeding **512 KB** (or **15 MB** on `/nutrition/*` image routes) are rejected with `413 Payload Too Large`.
- **HTTP Security Headers**: Every response injects `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `X-XSS-Protection: 1; mode=block`, `Strict-Transport-Security`, and `Referrer-Policy: strict-origin-when-cross-origin`.
- **Strict Specification CORS**: Hardened CORS policy avoiding wildcard credentials conflicts (`allow_credentials=False` with universal origin).
- **User Isolation & Auth Enforcement**: Production requests strictly verify Supabase JWT Bearer tokens (failing closed with HTTP 401 on missing/invalid tokens), including on `/payments/verify`. Dev/test bypass tokens (`test-token`, `dev-user-*`) are strictly disabled when `RENDER` is set or `APP_ENV=production` and require explicit `ALLOW_DEV_TOKENS=true` or `APP_ENV` in `test`/`dev`/`local`.

---

## 👤 Reviewer Guide

Recruiters and hiring managers can explore the app immediately without onboarding barriers:
1. **Zero-Friction Guest Mode**: On launch, anonymous authentication connects seamlessly with Supabase or falls back to local storage—no email or sign-up form required.
2. **Pre-Loaded Exercises & Routines**: Over 1,300+ categorized exercises and sample workout templates are available immediately on the home screen.
3. **Interactive Case Study & Architecture Simulator**: Recruiter case studies, interactive RAG simulator, and resume are live at [joelaah.github.io/project-pulsefit.html](https://joelaah.github.io/project-pulsefit.html).

---

## 🔐 Data Storage & Session Architecture

PulseFit AI demonstrates production-grade data persistence and session management across multiple layers:

| Layer | Technology | What It Stores |
|:--|:--|:--|
| **Anonymous Auth** | Supabase GoTrue (`signInAnonymously()`) | Per-device identity with auto-generated UUID — no signup form required |
| **Cloud Database** | Supabase PostgreSQL + RLS (11 tables, 39 policies, 11 triggers) | Profiles, workout sessions, exercises, sets, AI recommendations, nutrition logs, marketplace, payments, E2EE chat |
| **Local Persistence** | `SharedPreferences` | Routine templates, workout history, static E2EE keys |
| **Session Tokens** | Supabase JWT refresh tokens | Survive app restarts and browser refreshes automatically |
| **Row-Level Security** | `auth.uid()` bindings across all 11 tables | Users can only read/write their own data — enforced at DB level |
| **Web Manifest** | `manifest.json` + Flutter Web build | Installable web app metadata (cloud sync errors log locally without a background retry queue) |

### Security Model
- **Zero email/password friction**: Each device auto-creates a Supabase anonymous identity on first launch
- **Cloud sync with isolation**: Workout data syncs to Postgres and is scoped to the device's `auth.uid()` via RLS (failed sync calls log via `debugPrint` without a retry queue)
- **Local-first caching**: `SharedPreferences` stores routines and workout history locally; the bundled `1,324`-exercise catalog (`17.5 MB` `assets/data/exercises.json`) loads directly in Dart
- **JWT lifecycle**: Supabase manages token refresh automatically; sessions persist across restarts

---

## 📁 Repository Structure

```
fitness_app/
├── assets/                  # 1300+ exercise GIF/image database & icons
├── lib/
│   ├── core/
│   │   ├── config/          # Supabase & API environment bindings
│   │   ├── theme/           # PulseFit dark/neon design system & typography
│   │   └── widgets/         # Shared atomic UI components (chips, charts)
│   ├── features/
│   │   ├── auth/            # Anonymous auth & account upgrade flows
│   │   ├── chat/            # E2EE chat (static X25519 + HKDF-SHA256 + AES-256-GCM)
│   │   ├── exercises/       # Muscle-group filtered exercise picker
│   │   ├── home/            # Dashboard & daily overview
│   │   ├── nutrition/       # Calorie & macro logging
│   │   ├── payments/        # Razorpay Route split payments (sandbox dialog) & history
│   │   ├── routines/        # Routine builder, split manager, day planner
│   │   ├── trainers/        # Trainer discovery, filter criteria & profiles
│   │   └── workout/         # Live workout logger, timer & AI Coach screens
│   ├── main_screen.dart     # Navigation shell with contextual headers
│   └── main.dart            # Flutter entry point (Provider + flutter_bloc)
├── migrations/              # PostgreSQL schema & tamper-proof triggers
├── staging/                 # Docker Compose, mock Supabase & load testing
├── test/                    # 677 Flutter unit & widget tests across 59 files
├── tests/                   # 200 Python pytest integration, E2E & security tests (199 passed, 1 skipped in CI)
└── web/                     # Web deployment assets, splash screen & manifest
```

---

## 💳 Personal Trainer Marketplace, Razorpay Split Payments & E2EE Chat

PulseFit AI incorporates an enterprise-grade Personal Trainer Marketplace with automated split settlement, double-submit protection, and end-to-end encrypted real-time communications:

### 1. Razorpay Route Split Settlement & Platform Fee Engine
- **Deterministic 10% Platform Cut**: Fee splits calculated with high-precision `Decimal` arithmetic rounded via `ROUND_HALF_UP`, guaranteeing the invariant:
  $$\text{Amount} = \text{Platform Fee} + \text{Trainer Net Amount}$$
- **Direct Trainer Payouts**: Razorpay Route split transfer payloads are constructed automatically on order creation, ensuring instant settlement to trainer bank accounts while platform fees route to the admin treasury.

### 2. Dual-Layer Payment Idempotency Engine
- **Single-Instance In-Memory Lock Manager**: `IdempotencyLockManager` serializes concurrent order requests and caches results in memory (`PaymentStore._transactions`, suited to single-worker deployment).
- **PostgreSQL 23505 Collision Handler**: Database global `UNIQUE (idempotency_key)` constraint (`supabase_schema.sql:604`) catches distributed retries. Duplicate requests replay the original cached response with zero duplicate charges.
- **Constant-Time Verification & Sandbox Caveats**: Webhook callbacks (`X-Razorpay-Signature`) and client checkout signatures are evaluated using `hmac.compare_digest` to defend against timing attacks. Note: Route transfers currently use placeholder `acc_trainer_<id[:12]>` IDs and Flutter `razorpay_bridge.dart` opens a `RazorpaySandboxDialog` (returning `true` on mock fallback in `payment_service.dart`). `/payments/verify` enforces caller auth via `Depends(resolve_caller_id)` in `fitness-rag-api/payment_router.py`.

### 3. Client-Side E2E Encrypted Real-Time Chat
- **Ciphertext-Only Storage**: The server and database only store ciphertext (`chat_messages`). Messages are encrypted and decrypted on user devices.
- **Cryptographic Primitives (`crypto_service.dart`)**:
  - **Key Agreement**: Diffie-Hellman over Curve25519 (X25519 ECDH).
  - **Key Derivation**: HKDF-SHA256 with domain-specific salt (`PulseFit-E2EE-v1-Salt`) and info (`PulseFit-AES-256-GCM-Key`) tags.
  - **Authenticated Encryption**: AES-256-GCM with 96-bit cryptographically random nonces and 128-bit authentication tags (MAC).
- **Security Limitation (Static Keys)**: Uses static per-pair keys persisted in plaintext `SharedPreferences` (`crypto_service.dart:145`, with deterministic fallback `(i*7+13)%256`) rather than ephemeral ECDH / forward secrecy.
- **Tamper-Evident**: Any bit alteration to the ciphertext or authentication tag results in immediate GCM decryption rejection.

### 4. PostgreSQL Tamper-Proof Triggers & Multi-Tenant RLS
- **Immutability Triggers**: `BEFORE INSERT OR UPDATE` triggers (`11` triggers total across `supabase_schema.sql`) force platform fee defaults and prevent trainers or hijacked client tokens from altering their cut or faking verification status.
- **Row-Level Security (RLS)**: Enforced across all **11 tables / 39 RLS policies** in `supabase_schema.sql` (including the 5 marketplace & chat tables: `trainer_profiles`, `payment_transactions`, `chat_conversations`, `chat_messages`, `encryption_keys`).

### 5. Verified Test Results Across the Ecosystem
- **Flutter/Dart Unit & Widget Suite (`test/`)**: **677/677 passed** across 59 files (`flutter test --no-pub`).
- **RAG & Math Guardrail Suite (`fitness-rag-api/tests/`)**: **108/108 passed** (`test_fitness_math.py`: 35, `test_fitness_math_edge_cases.py`: 25, `test_math_guardrails.py`: 15, `test_nutrition_router.py`: 14, `test_rag_pipeline.py`: 6, `test_schema_drift_and_fallback.py`: 13 — with mocked GenAI/Qdrant/Cohere/Supabase). Note: `scripts/test_pipeline_verification.py` requires a live `:8000` server.
- **Python Integration, E2E & Security Suite (`tests/`)**: **199 passed, 1 skipped** in GitHub Actions CI (`200` collected; `test_schema_file_includes_anonymous_cleanup_policy` skips in CI because `supabase_schema.sql` is excluded from the public repo). All marketplace, payment, E2EE, and RLS tests pass.
- **Detailed Report**: Read the complete breakdown in [MARKETPLACE_SECURITY_AND_TESTING.md](MARKETPLACE_SECURITY_AND_TESTING.md).

---

## 📊 Staging Infrastructure & Concurrency Load Test

PulseFit AI was tested against the local in-memory Python staging server (`mock_supabase_server.py` on `127.0.0.1:54321`) under a **500 concurrent virtual user** swarm simulated with Locust (local CSV/HTML reports are written to gitignored `reports/`):

| Metric | Result | Benchmark Threshold | Status |
|---|---|---|---|
| **Concurrent Users** | **500 virtual users** | 100 users | Achieved |
| **Peak Throughput** | **676.17 requests/sec** | > 150 req/s | Achieved (Mock Staging) |
| **Total Requests** | **20,002 requests** | 10,000 requests | Completed |
| **Nominal Success Rate** | **99.96%** (8 / 20,002 failures, 0.04%) | > 99.5% | Passed (Mock Staging)* |
| **Median Latency (p50)** | **160 ms** | < 300 ms | Measured (Mock) |
| **95th Percentile (p95)** | **310 ms** (p99: 490 ms) | < 800 ms | Measured (Mock) |

> *\*Scope note: This Locust run targeted the local in-memory `mock_supabase_server.py` rather than live Supabase/Render, and `locustfile.py:224` counted `2.0B` `/exercises` responses and `404` responses on `/rest/v1/rpc/get_workout_recommendation` as successes.*  
> 📖 **Full Telemetry & Docker Setup**: See the case study in [STAGING_AND_PERFORMANCE_CASE_STUDY.md](STAGING_AND_PERFORMANCE_CASE_STUDY.md).

---

## 🚀 Getting Started

### Prerequisites
- [Flutter SDK](https://flutter.dev/docs/get-started/install) (v3.22+)
- [Google Chrome](https://www.google.com/chrome/) for Web testing

### 1. Clone the repository
```bash
git clone https://github.com/joelaah/fitness_app.git
cd fitness_app
```

### 2. Install dependencies
```bash
flutter pub get
```

### 3. Run Locally
```bash
# Run in Chrome
flutter run -d chrome

# Or run with custom RAG API endpoint
flutter run -d chrome --dart-define=RAG_API_URL=https://fitness-rag-api.onrender.com
```

### 4. Build for Web
```bash
flutter build web --release --base-href /fitness_app/
```

---
## 📜 Acknowledgments & Data Sources
- **Exercise Database:** Exercise movements and instructional data are sourced from the open-source [`hasaneyldrm/exercises-dataset`](https://github.com/hasaneyldrm/exercises-dataset) under the MIT License.
## 👨‍💻 Author

**Joel Lalruatkima**  
- **Portfolio:** [https://joelaah.github.io/](https://joelaah.github.io/)  
- **GitHub:** [@joelaah](https://github.com/joelaah)  
- **Email:** [joelapachuau64@gmail.com](mailto:joelapachuau64@gmail.com)
