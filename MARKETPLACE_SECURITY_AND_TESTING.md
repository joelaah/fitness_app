# 💳 PulseFit AI – Personal Trainer Marketplace, Split Payments & E2EE Chat Case Study

[![Audit Status](https://img.shields.io/badge/Security_Audit-39_RLS_Policies_%26_HMAC-brightgreen?style=for-the-badge&logo=shield&logoColor=white)](#)
[![Tests Passing](https://img.shields.io/badge/Tests-677_Dart_%7C_108_RAG_%7C_200_Pytest-blue?style=for-the-badge&logo=pytest&logoColor=white)](#)
[![Payments](https://img.shields.io/badge/Payment_Engine-Razorpay_Route_Split-528FF0?style=for-the-badge&logo=razorpay&logoColor=white)](#)
[![Cryptography](https://img.shields.io/badge/E2E_Chat-X25519_%2B_AES--256--GCM-20BA68?style=for-the-badge&logo=signal&logoColor=white)](#)

---

## 🏛️ Executive Summary

PulseFit AI has expanded from a local-first workout tracker with an AI copilot into a **Personal Trainer Marketplace** featuring:
1. **Razorpay Route Split Payments**: Dynamic 10% platform fee deduction calculated via high-precision `Decimal` arithmetic (`ROUND_HALF_UP`) with placeholder transfer accounts (`acc_trainer_<id[:12]>`) and a `RazorpaySandboxDialog` client checkout flow.
2. **Dual-Layer Payment Idempotency Engine**: A single-instance in-memory lock manager (`IdempotencyLockManager`) paired with PostgreSQL global `UNIQUE (idempotency_key)` constraint deduplication (`23505`), preventing duplicate debits within an instance and across database retries.
3. **Client-Side E2E Encrypted Chat (`crypto_service.dart`)**: X25519 ECDH key agreement, HKDF-SHA256 key derivation (`Salt="PulseFit-E2EE-v1-Salt"`, `Info="PulseFit-AES-256-GCM-Key"`), and AES-256-GCM authenticated encryption with 96-bit nonces and 128-bit MAC tags. Note: uses static per-pair keys stored in plaintext `SharedPreferences` (with deterministic fallback `(i*7+13)%256`) rather than ephemeral ECDH / forward secrecy.
4. **PostgreSQL Tamper-Proof Triggers & RLS**: **39 RLS policies** and **11 triggers** across **11 tables** in `supabase_schema.sql`, enforcing platform fee immutability and multi-tenant isolation.
5. **Verified Test Coverage Across the Ecosystem**: **677/677** Flutter/Dart tests passing across 59 files, **108/108** mocked RAG & math guardrail tests passing in `fitness-rag-api/tests/`, and **199 passed, 1 skipped** (`200` collected) in GitHub Actions CI for `fitness_app/tests/` (all marketplace, payment, E2EE, and RLS tests pass; `test_schema_file_includes_anonymous_cleanup_policy` skips in CI because `supabase_schema.sql` is excluded from the public repo).

---

## 🏗️ Technical Architecture

### 1. Razorpay Split Payment & Idempotency Pipeline

```mermaid
sequenceDiagram
    autonumber
    actor Client as 📱 Flutter Client
    participant API as ⚡ FastAPI Backend (/payments)
    participant Lock as 🔒 Idempotency Manager
    participant DB as 🗄️ Supabase PostgreSQL
    participant RZP as 💳 Razorpay Gateway

    Client->>API: POST /payments/create-order<br/>{trainer_id, amount, idempotency_key}
    API->>Lock: Acquire Lock(idempotency_key)
    alt Cache Hit (Replay)
        Lock-->>API: Return Cached Order
        API-->>Client: 200 OK (Original Order Details)
    else First Request
        API->>DB: Check Unique Constraint (idempotency_key)
        API->>API: Calculate Fee (10% Platform Cut, 90% Trainer)
        API->>API: AES-256-GCM Encrypt Sensitive Metadata
        API->>RZP: Create Split Order (Razorpay Route)
        RZP-->>API: order_id
        API->>DB: Insert payment_transactions (status='created')
        API->>Lock: Cache Order Result
        API-->>Client: 200 OK {order_id, amount, currency}
    end

    Client->>Client: Open Razorpay Checkout Sheet
    Client->>API: POST /payments/verify<br/>{order_id, payment_id, signature}
    API->>API: Constant-Time HMAC-SHA256 Verification
    API->>DB: Transition status='captured' (Service Role)
    API-->>Client: 200 OK (Payment Verified)
```

---

### 2. Client-Side X25519 + AES-256-GCM E2E Encrypted Real-Time Chat

```mermaid
graph LR
    subgraph "Client A (User)"
        KA["X25519 Private Key A"] --> ECDH1["ECDH Shared Secret"]
        KB_pub["Trainer Public Key B"] --> ECDH1
        ECDH1 --> HKDF1["HKDF-SHA256 Key Derivation"]
        HKDF1 --> AES1["AES-256-GCM Encrypt"]
        Plaintext["Hello Coach!"] --> AES1
    end

    subgraph "Server & Database (Zero-Knowledge)"
        AES1 -->|"Ciphertext + 96-bit Nonce + 128-bit MAC"| PostgREST["PostgREST / Supabase"]
        PostgREST --> DB[("chat_messages<br/>(Stores ONLY Ciphertext)")]
    end

    subgraph "Client B (Personal Trainer)"
        DB -->|"Realtime Stream"| Decrypt["AES-256-GCM Decrypt"]
        KB["X25519 Private Key B"] --> ECDH2["ECDH Shared Secret"]
        KA_pub["User Public Key A"] --> ECDH2
        ECDH2 --> HKDF2["HKDF-SHA256 Key Derivation"]
        HKDF2 --> Decrypt
        Decrypt --> Output["Hello Coach!"]
    end
```

---

## 🛡️ Security Invariants & Attack Surface Hardening

| Attack Vector | Vulnerability Class | Mitigation Implemented |
|---|---|---|
| **Platform Fee Tampering** | Parameter Tampering (CWE-472) | PostgreSQL `BEFORE INSERT OR UPDATE` trigger overrides any client-supplied fee to 10.00% automatically unless executed by `service_role`. |
| **Payment Status Forgery** | State Machine Spoofing (CWE-20) | PostgREST RLS policy restricts `INSERT` and `UPDATE` check constraints to `status = 'created'`. Transitions to `captured` require backend HMAC verification via service-role key. |
| **Network Retry Duplicate Charges** | Race Condition (CWE-362) | Dual-layer idempotency: single-instance in-memory `IdempotencyLockManager` (`PaymentStore._transactions`, holds `self.lock` across Supabase HTTP I/O) + global `UNIQUE (idempotency_key)` constraint (Postgres error code `23505`). |
| **Timing Attack on Signature** | Side-Channel Timing (CWE-208) | Constant-time string comparison using `hmac.compare_digest` for all client verification signatures and webhook HMAC-SHA256 digests. *(Caveat: `/payments/verify` currently lacks a JWT auth dependency and `payment_router.py` accepts raw UUIDs in dev flows; Flutter `payment_service.dart` falls back to returning `true` when a mock order exists.)* |
| **E2E Message Tampering** | Integrity Violation (CWE-353) | AES-256-GCM with 128-bit GCM auth tags (`96`-bit nonce). A single bit-flip in the ciphertext or nonce causes decryption failure. *(Caveat: static per-pair X25519 keys are stored in plaintext `SharedPreferences` with deterministic fallback `(i*7+13)%256`, so forward secrecy is not implemented.)* |
| **Cross-Tenant Data Leakage** | Broken Object Level Authorization (BOLA) | Row-Level Security (RLS) policies across 11 tables (39 policies total in `supabase_schema.sql`) enforce two-party isolation on `chat_conversations`, `chat_messages`, and `payment_transactions` (`auth.uid() = user_id OR auth.uid() = trainer_id`). |

---

## 🧪 Comprehensive Verification Matrix & Observed Test Results

### 1. Live Test Execution Breakdown

| Suite | Focus | Tests | Result | Runtime |
|---|---|:---:|:---:|:---:|
| **`fitness_app/tests/` (Python Pytest, CI)** | Marketplace, payments, E2EE, mock Supabase, RLS, Tier 1–4 E2E, RAG integration | **200** | **199 passed, 1 skipped*** | 1.98s |
| **`fitness-rag-api/tests/` (Python Pytest, CI)** | `test_fitness_math.py` (35), `test_fitness_math_edge_cases.py` (25), `test_math_guardrails.py` (15), `test_nutrition_router.py` (14), `test_rag_pipeline.py` (6), `test_schema_drift_and_fallback.py` (13) | **108** | **108 passed (100%)** | 2.24s |
| **`fitness_app/test/` (Flutter/Dart Suite)** | Full client unit & widget suite across 59 Dart test files (including `payment_idempotency_test.dart`, `crypto_service_test.dart`, `trainer_bloc_test.dart`) | **677** | **677 passed (100%)** | CI |

*\*Note*: `test_schema_file_includes_anonymous_cleanup_policy` skips in CI because `supabase_schema.sql` is excluded from the public repository. `tests/test_backend_payment_math_and_tamper.py` is ignored in CI because it imports `payment_router` from the sibling `fitness-rag-api` repo. Additionally, `fitness-rag-api/scripts/test_pipeline_verification.py` targets a live `:8000` server.

### 2. Marketplace & Security Gate Coverage

```
================================================================================
MARKETPLACE, PAYMENTS & E2EE SECURITY VERIFICATION SUMMARY
================================================================================
[PASS] Schema & Contracts   : 11 tables, 39 RLS policies, 11 triggers
[PASS] Security & HMAC      : hmac.compare_digest + AES-256-GCM verified
[PASS] Concurrency & Replay : IdempotencyLockManager + 23505 global key verified
[PASS] RLS & Isolation      : Two-party chat & payment isolation verified
[PASS] Client Dart Suite    : 677/677 tests passed across 59 files
================================================================================
```

---

## 📦 How to Run the Verification Suites Headlessly

### 1. Run Backend Integration, Marketplace & E2E Tests (CI: 199 Passed, 1 Skipped)
```bash
cd fitness_app
python -m pytest tests/ --ignore=tests/test_backend_payment_math_and_tamper.py -v
```

### 2. Run RAG, Math Guardrails & Nutrition Tests (108 Passed, Mocked External APIs)
```bash
cd fitness-rag-api
python -m pytest tests/ -v
```

### 3. Run Flutter Client-Side Unit & Widget Tests (677 Passed Across 59 Files)
```bash
cd fitness_app
flutter test
```

---

## 👨‍💻 Engineering Author
**Joel Lalruatkima**  
- **Live Demo:** [https://joelaah.github.io/fitness_app/](https://joelaah.github.io/fitness_app/)  
- **Portfolio:** [https://joelaah.github.io/project-pulsefit.html](https://joelaah.github.io/project-pulsefit.html)  
- **GitHub:** [@joelaah](https://github.com/joelaah)  
