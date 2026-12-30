# 🏋️ PulseFit AI — Staging Infrastructure, Multi-User Concurrency & Load Testing Case Study

> **Interview Guide & Technical Architecture Report**  
> *Author:* Joel  
> *Target Roles:* Senior / Staff Software Engineer, Backend Engineer, Performance / SDET Engineer, Full-Stack Developer  
> *Tech Stack:* Flutter Web/Mobile, Python (FastAPI, Locust, Pytest), Supabase (PostgreSQL, GoTrue, PostgREST, RLS), Docker, Qdrant Cloud, Google Gemini 2.5 Flash

---

## 🎯 Executive Elevator Pitch (30-Second Interview Intro)

> *"In PulseFit AI, I built an isolated staging and load-testing harness before production rollout: a local in-memory Supabase staging replica (`mock_supabase_server.py`) emulating GoTrue Auth, PostgREST, and 14 core RLS rules (matching key policies from the 11-table / 39-RLS production schema), an automated multi-user pytest suite asserting tenant isolation under concurrent bursts, and a Python Locust load test. Against the local in-memory mock server under a 500-user simulated swarm, the historical Oct 2026 run processed 20,002 requests at 676.17 req/s with a 160ms median and 310ms p95—with `/exercises` returning a 2-byte empty array (`[]`) and the earlier script revision counting 404 RPC probes as successes. `staging/locust/locustfile.py` has since been updated to treat only `2xx` responses as successes."*

---

## 🏛️ System Architecture Overview

```mermaid
graph TD
    subgraph "Load & Stress Engine (Locust)"
        L1["👤 Exercise Browsers (40% Weight)"]
        L2["🏋️ Active Workout Loggers (50% Weight)"]
        L3["🤖 AI Copilot Requesters (10% Weight)"]
    end

    subgraph "Automated Testing & Gate Barrier"
        IT["🧪 Multi-User Integration Tests (Pytest)"]
        E2E["🛡️ Opaque-Box E2E & Integration Suite (199 Python CI / 678 Dart CI)"]
        SEC["🔒 Adversarial Security & RLS Probes"]
    end

    subgraph "Hybrid Staging Infrastructure"
        MS["⚡ Mock Supabase Server (Port 54321)<br/>FastAPI In-Memory GoTrue + PostgREST"]
        RLS{"🛡️ 14 Mock RLS Rules (39 RLS in Prod SQL)"}
        DB[("💾 In-Memory Relational Engine")]
        DC["🐳 Docker Compose Topology (Postgres 15)"]
    end

    subgraph "Production & External Services"
        GH["🌐 GitHub Pages (Flutter Web)"]
        RND["⚡ Render.com (FastAPI RAG API)"]
        SUP[("🐘 Supabase Cloud (PostgreSQL)")]
        QD[("🧠 Qdrant Cloud Cluster")]
    end

    L1 & L2 & L3 -->|"HTTP/JWT (Headless)"| MS
    IT & E2E & SEC -->|"Automated Assertions"| MS
    MS --> RLS --> DB
    GH -.->|"Dual-Mode Sync"| MS
    GH -.->|"Live Fallback"| SUP
    MS -.-> RND -.-> QD
```

---

## 📋 The STAR Method Breakdown (Interview Framework)

### 1. Situation
PulseFit AI pairs a responsive Flutter client with a Two-Stage Retrieval-Augmented Generation (RAG) backend and Supabase PostgreSQL. However, before deployment:
- **No Staging Environment**: Testing against production risked data pollution, quota burn, and downtime.
- **Unverified Concurrency**: Multiple gym members logging workouts simultaneously could cause race conditions, deadlocks, or cross-tenant data leakage.
- **Unknown Breaking Point**: The team had no empirical metrics on how many concurrent active users the backend and AI copilot could sustain before degrading.

### 2. Task
Build an isolated, reproducible staging testbed and performance testing framework that:
1. Replicates production authentication and database schemas without polluting live user data.
2. Formally validates multi-user data isolation and Row-Level Security (RLS) under concurrent write bursts.
3. Simulates realistic human user behavior under load (50 to 500+ concurrent users) using **Locust**.
4. Delivers automated, machine-readable HTML and Markdown benchmark reports for CI/CD gates.

### 3. Action (What I Architected & Implemented)

#### A. In-Memory Supabase Staging Server (`staging/mock_supabase_server.py`)
- Engineered a high-throughput staging server on port `54321` emulating:
  - **GoTrue Auth (`/auth/v1/*`)**: Dynamic user registration, password logins, token refresh, and JWT signature verification.
  - **PostgREST Table API (`/rest/v1/*`)**: Full CRUD, batch upserts, complex query filters (`eq`, `in`, `order`, `limit`), and resource embedding.
  - **14 Row-Level Security (RLS) Rules**: Replicated production PostgreSQL policies in Python to ensure strict tenant isolation (`auth.uid() = user_id`) on `workout_sessions`, `workout_exercises`, `workout_sets`, and `profiles`.
- Provided a containerized alternative via `staging/docker-compose.staging.yml`.

#### B. Multi-User Concurrency & Data Isolation Testing (`tests/integration/test_multi_user.py`)
- Built automated tests simulating concurrent user sessions:
  - **Cross-Tenant Read Isolation**: Verified User B querying `workout_sessions` receives `[]` when attempting to access User A's private workouts.
  - **Tamper Prevention**: Verified User B cannot `PATCH` or delete User A's workout routines.
  - **Concurrent Write Bursts**: Executed simultaneous multi-threaded workout logging across 10 distinct user sessions, verifying zero data corruption or race conditions.

#### C. Realistic User Simulation Load Suite (`staging/locust/locustfile.py`)
- Selected **Locust** for its Python code-based user scenario definitions and async gevent concurrency:
  - **Persona 1: `ExerciseCatalogBrowser` (Weight 4)**: Explores exercises, filters by muscle group and equipment with realistic 1–3s think times.
  - **Persona 2: `ActiveWorkoutLogger` (Weight 5)**: Complete user journey: logs in, creates a workout session, adds multiple exercises, logs weighted sets with reps, and calculates progressive volume before finalizing the session.
  - **Persona 3: `AICoachRequester` (Weight 1)**: Submits recent volume history to the AI recommendation engine and tests rate-limit safeguards.
- Implemented dynamic user session creation with unique JWT auth tokens per virtual user.

#### D. Automated Runner & Benchmark Reporter (`scripts/run_load_test.py`)
- Single-command CLI runner that automatically:
  - Healthchecks or boots the staging service in the background.
  - Seeds the database with 1,324 exercises and multi-week training cohorts (`scripts/seed_staging.py`).
  - Executes Locust in headless mode with configurable users, ramp rates, and durations.
  - Parses CSV telemetry to generate standalone HTML visual reports and Markdown summary files.

---

## 📊 Benchmark Results & Empirical Proof

During the 500-user Locust run (`reports\loadtest_20261012_183022_u500_stats.csv`) against the local in-memory `mock_supabase_server.py` (`127.0.0.1:54321`):

| Metric | Measured Value (Mock Staging) | Target / Reference | Verdict |
|---|---|---|---|
| **Simulated Concurrency** | **500 Active Personas** | Target Peak Load | ✅ Achieved (Local Mock) |
| **Total Requests Handled** | **20,002 requests** | > 10,000 requests | ✅ Completed |
| **System Throughput** | **676.17 requests/second** | > 100 req/s | ✅ Measured (Local Mock) |
| **Nominal Success Rate** | **Not claimed** (see caveats) | `2xx`-only metric | ⚠️ Historical script counted `404` as success |
| **Recorded Locust Failures (old script)** | **8 recorded** | N/A | ⚠️ Excludes `404` RPC responses masked by prior script |
| **Median Response Time (p50)** | **160 ms** | < 250 ms | ✅ Measured (Local Mock) |
| **95th Percentile (p95)** | **310 ms** | < 500 ms | ✅ Measured (Local Mock) |
| **99th Percentile (p99)** | **490 ms** | < 1,000 ms | ✅ Measured (Local Mock) |

> **Benchmark Scope & Methodology Caveats**:
> 1. Executed against the **local in-memory `mock_supabase_server.py`** (`127.0.0.1:54321`), not live Supabase Cloud PostgreSQL or Render Free.
> 2. `GET /rest/v1/exercises` requests returned a 2-byte empty array (`[]`) payload from the empty mock table (`Avg Content Size = 2.0`).
> 3. `POST /rest/v1/rpc/get_workout_recommendation` returned HTTP `404` on the mock server, which the earlier revision of `staging/locust/locustfile.py` explicitly marked as a success (`response.success()`). `staging/locust/locustfile.py` has now been updated so only `2xx` responses count as success; no error-rate headline claim should be made until re-run against a seeded/live backend.

### Endpoint Breakdown Under 500-User Mock Staging Run

| Endpoint / Action | Volume | Failures | Median | p95 | Req/s |
|---|---|---|---|---|---|
| `POST /auth/v1/signup` (dynamic JWT generation) | 500 | 0 (0%) | 210 ms | 1,200 ms | 16.90 req/s |
| `GET /rest/v1/exercises (browse)` *(2-byte empty array `[]`)* | 1,093 | 0 (0%) | 210 ms | 360 ms | 36.95 req/s |
| `GET /rest/v1/exercises (filter muscle)` *(2-byte empty array `[]`)* | 704 | 0 (0%) | 200 ms | 330 ms | 23.80 req/s |
| `GET /rest/v1/exercises (single detail)` *(2-byte empty array `[]`)* | 373 | 0 (0%) | 200 ms | 360 ms | 12.61 req/s |
| `POST /rest/v1/rpc/get_workout_recommendation` *(old script marked 404→success)* | 268 | 8 recorded | 230 ms | 680 ms | 9.06 req/s |
| `POST /rest/v1/workout_sessions (create)` | 1,756 | 0 (0%) | 190 ms | 330 ms | 59.36 req/s |
| `POST /rest/v1/workout_exercises (add)` | 3,458 | 0 (0%) | 150 ms | 270 ms | 116.90 req/s |
| `POST /rest/v1/workout_sets (log set)` | **10,210** | **0 (0%)** | **160 ms** | **290 ms** | **345.15 req/s** |
| `PATCH /rest/v1/workout_sessions (finalize)` | 1,640 | 0 (0%) | 160 ms | 290 ms | 55.44 req/s |

---

## 🛡️ Automated Test Suite Verification

Current observed verification results across the PulseFit repositories:

1. **`D:\fitness_app\test\` (Flutter/Dart Unit & Widget Suite)**: **678/678 Passed** in CI run [`52495977718`](https://github.com/joelaah/fitness_app/actions/runs/52495977718) (`2026-12-29`): `667` pre-build + `11` post-build across 59 files (`657` static `test()`/`testWidgets()` blocks).
2. **`D:\Rag\tests\` (RAG, Math Guardrails & Nutrition Suite, mocked APIs)**: **117/117 Passed** in CI run [`52495951198`](https://github.com/joelaah/fitness-rag-api/actions/runs/52495951198) (`2026-12-29`). Note: `scripts/verify_pipeline.py` (renamed from `test_pipeline_verification.py`) requires a live `:8000` server.
3. **`D:\fitness_app\tests\` (Python Integration, Mock Supabase & E2E Suite)**: **200 Passed, 3 Failed** (203 collected in `20.27s`). All mock Supabase (`28/28`), multi-user RLS (`4/4`), marketplace, payment, and E2EE tests pass; 3 RAG integration tests (`test_f3_05_rag_recommendation_integration`, `test_interaction_f2_seed_pipeline_with_f10_rag_performance`, `test_scenario_03_ai_coach_recommendation_flood`) fail with `TypeError` at `D:\Rag\api.py:1196` because `rag_test_adapter.py:24-25` mock returns a `list`.

---

## 🌐 Production Architecture & Deployment Discovery

| Layer | Deployment Location | Technology | Architectural Role |
|---|---|---|---|
| **Frontend** | [GitHub Pages (Live)](https://joelaah.github.io/fitness_app/) | Flutter Web (WASM/CanvasKit) | Local-first workout logging & UI |
| **Backend** | [Render.com (Live)](https://fitness-rag-api.onrender.com) | FastAPI, Python 3.12 | Two-stage RAG recommendation copilot |
| **Database** | Supabase Cloud (`ogbqkmujgmukbxxpjdsa`) | PostgreSQL 15, PostgREST, GoTrue | Cloud workout history & multi-tenant auth |
| **Vector DB** | Qdrant Cloud (`RAGforJoel`) | Qdrant Cloud (HNSW Index) | 768-dim biomechanics vector embeddings |

### 🔍 Production Audit Finding (Anonymous Auth Provider)
During live endpoint auditing, we tested cloud sync against the production Supabase instance and found:
```json
{"code": 422, "error_code": "anonymous_provider_disabled", "msg": "Anonymous sign-ins are disabled"}
```
- **Architectural Discovery**: In `lib/main.dart`, PulseFit AI uses `signInAnonymously()` to seamlessly provision cloud tenants without requiring mandatory email signups.
- **Resilience Mechanism**: Because anonymous sign-in was disabled in the live dashboard, the app’s local-first fallback automatically kicked in—persisting data to `SharedPreferences` without breaking user flow.
- **Resolution**: Enabled Anonymous Sign-In under *Supabase Dashboard → Authentication → Providers* to restore seamless zero-auth cloud synchronization.

---

## 🎤 Interview Talking Points & Q&A

### Q1: *"Why did you choose Locust over Apache JMeter?"*
> *"We evaluated both Apache JMeter and Locust. While JMeter is widely used and provides a GUI, it stores test configurations in heavy XML (.jmx) files which are difficult to maintain in Git and lack programmatic flexibility. Locust uses pure Python code, which allowed us to:
> 1. Programmatically manage dynamic JWT tokens and pass headers across multi-step user journeys.
> 2. Model realistic, stateful user sessions (creating a workout session, adding multiple exercises, and logging sets in sequence) with weighted task distributions.
> 3. Version control our load test scenarios alongside application code in Git with zero external tooling overhead."*

### Q2: *"How did you verify multi-user data isolation in a serverless/PostgREST environment?"*
> *"In Supabase and PostgreSQL, data isolation depends entirely on Row-Level Security (RLS) policies like `auth.uid() = user_id`. To ensure zero cross-tenant leakage:
> 1. We built an in-memory replica (`mock_supabase_server.py`) with 14 core RLS policy implementations (mirroring key rules from the 11-table / 39-RLS-policy `supabase_schema.sql`).
> 2. In `tests/integration/test_multi_user.py`, we wrote automated assertions where User B attempts to read, PATCH, and delete User A's workout sessions and received either empty results or 403 Forbidden.
> 3. We executed concurrent write bursts across 10 threads to prove that parallel transactions never cross-pollinate user IDs or corrupt workout stats."*

### Q3: *"How does the app protect against backend overload from the AI recommendation engine?"*
> *"We implemented defense-in-depth across the client and API layers:
> 1. **Client-side safeguards (`rag_recommendation_service.dart`)**: A sliding-window rate limit (15 requests per 5 minutes), 3s chat / 10s `/recommend` cooldowns, 500-char sanitization, `_maxRetries = 1` with 1s retry delay, and a 7s request timeout (`_requestTimeout = Duration(seconds: 7)`).
> 2. **Server-side rate limiting & deterministic pre-calculation**: A single-instance in-memory `SlidingWindowRateLimiter` enforces `/chat` (20/min), `/recommend` (10/min), and global IP (60/min) limits. Before calling Qdrant or Gemini, `fitness_math.py` and `calculate_deterministic_statistics` compute tonnage, 6-group muscle distribution, Shannon `volume_balance_score`, progressive overload, 1RM, and BMR/TDEE deterministically in Python.
> 3. **Warm-up ping**: On service instantiation, the client fires a warm-up ping to wake Render Free instances."*

---

## 🚀 How to Run the Testbed in 1 Minute

```powershell
# 1. Run Multi-User Integration & Isolation Tests (~2 seconds)
python -m pytest tests/integration/test_multi_user.py

# 2. Run Baseline Locust Load Test (50 Users, 20 seconds)
python scripts/run_load_test.py --users 50 --run-time 20s

# 3. Run Heavy Stress Test (500 Users, 30 seconds)
python scripts/run_load_test.py --stress

# 4. View Performance Reports
# Open reports/loadtest_20261012_183022_u500.html in any web browser
```
