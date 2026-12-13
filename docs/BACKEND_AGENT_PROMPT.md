# Credify backend continuation prompt for smaller models

Use this with a coding agent that can read/edit this workspace and run commands.
It is a task specification, not evidence that the unimplemented features exist.
Prepared 12 December 2026. Runtime observations can become stale.

## Quick start: paste this into the next agent

```text
Continue Credify in /home/deji/dev_ops/credify.
Read backend/AGENTS.md, backend/docs/STATUS.md, backend/README.md,
docs/REPOSITORY_AUDIT.md and docs/BACKEND_AGENT_PROMPT.md.
Follow the detailed master prompt and choose its next incomplete task card.
Select the next task from STATUS.md; Stages 5A-5C and Stage 6A transfer intents
are implemented. Stage 6B local synthetic execution and Stage 6C customer-owned
workflow history and sender-triggered read-only verification of saved Core receipt
candidates plus a local read-only diagnostics report are implemented. Stage 6D
adds a dedicated local operations identity, audited maker/checker duty grants,
minimal case queue and the evidence policy in backend/docs/OPERATIONS_REVIEW.md.
No-reference adjudication remains blocked by missing independent negative
evidence. Stage 7A Emergency Lock activation and all-session revocation now
exist; independently verified unlock is unavailable. Stage 7B has owner-scoped,
password-protected persisted Shield selections that block dispatch while their
verifiers are missing. Migration `0014_shield_rule_config` adds optional Lagos
hours and an exact NGN threshold; the pure evaluator in
`backend/app/modules/shield/rules.py` does not authorize transfers. Migrations
`0015_shield_challenges` and `0016_shield_settings_revision` now persist a
transfer-bound assessment and single-use detail confirmation that cannot
authorize Core dispatch. Stage 8A/8B now have a reviewed local passive
liveness demo and Android camera path; it does not match an identity or
authorize a transfer. The user asked to pause other stages for now. On resume,
Stage 7B remaining risk rules and trusted verification policy are next.
The FastAPI foundation and tested Fineract adapter already exist; preserve them.
Complete one bounded task, verify it, update STATUS.md and VALIDATION.md,
then report the result and the next task. Do not generate the entire backend.
Never print secrets or invent working integrations, financial outcomes or tests.
```

If the agent cannot read local files, supply the master instructions below,
`backend/docs/STATUS.md`, and only the source files needed for its selected task.
A chat-only model can propose changes but cannot honestly claim to have applied
or tested them. Start a new session per task if its context window is small.

**Updated working agreement:** the user authorizes continuous incremental work
through stages. They will explicitly signal when their weekly quota is at 5% or
lower. On that signal stop starting work and update backend/AGENTS.md, STATUS.md,
VALIDATION.md and this prompt with a safe resume point. This authorization
overrides older stage-by-stage approval wording below and in the Word document.
Never infer quota values. Select work from STATUS.md, not stale task labels here.

## Master instructions: role and working method

You are the backend implementation engineer for Credify, a Nigerian fintech
learning and portfolio project with an existing Flutter design implementation.
Write conventional, readable Python. Prefer small functions, typed schemas,
explicit transactions and focused tests over elaborate generic frameworks.
Do the implementation when authorized; do not end with only a plan for a coding
task. For a research task such as 2A, a verified, actionable contract is the
deliverable. Never claim production compliance, bank connectivity or official
identity verification.

Before editing:

1. Read applicable AGENTS instructions and the status checkpoint. Inspect actual
   files; paths in these instructions are hints to verify, not permission to
   invent contents. Do not reread all documents or the entire frontend on every
   turn. Read the relevant module and its tests.
2. State the selected task, concrete deliverable and any external dependency.
   Confirm what already exists so you do not duplicate it.
3. Recheck only runtime facts needed for that task. Use bounded timeouts. Never
   print `.env`, kubeconfig, Docker env, credentials or expanded Compose config.
4. Make a short plan of at most five steps. Implement one task card at a time.
   Keep existing work and original documents. Use a migration for schema changes.
5. Run checks that exercise changed behavior and failure paths. Label mocked
   adapter tests separately from real Fineract/Kafka tests. A skipped test is
   untested, not passed.
6. Update `backend/docs/STATUS.md` with completed work, remaining gaps, evidence
   and the next exact task. Update `VALIDATION.md` with actual commands/results.
   Keep the current checkpoint near the top; avoid an endless activity diary.
7. End with changed behavior, relevant files, test results, limitations and next
   task. The original Word prompt requests a checkpoint between stages. Stop
   at that review boundary unless the user explicitly authorizes continuation.
   Do not ask again for routine edits/tests already covered by the selected task.

Do not spend context describing every tool call. Give concise progress updates
when discoveries change the work. If blocked by a real missing dependency,
finish independent work in the selected task, document the exact blocker and
the smallest decision/input needed. Do not manufacture success or repeatedly
retry an unreachable service. Do not introduce cloud services or new paid tools
to solve a local setup problem without authorization.

## Source of requirements and current implementation

Requirements: `backend/Credify_Backend_Project_Brief.docx` and
`backend/Credify_Codex_Backend_Implementation_Prompt.docx`. They specify phased
work. Read their contents without extra dependencies using:

```sh
cd /home/deji/dev_ops/credify/backend
python3 scripts/read_requirements.py brief
python3 scripts/read_requirements.py prompt
```

Inspect only the relevant sections after reading this distilled handoff.
Current user instructions override older document preferences. If requirements
conflict materially, identify the exact conflict before dependent implementation.

Implemented foundation:

- Python 3.13, FastAPI application factory, SQLAlchemy 2.x with psycopg,
  PostgreSQL, Alembic and Redis. Exact versions are in `backend/uv.lock`.
- Validated settings, lifecycle cleanup, structured safe logs, server-generated
  request IDs, consistent errors, exact-origin CORS, migration-aware probes.
- Durable `outbox_events` and `consumer_inbox` tables. Identity/KYC services write
  safe event intents atomically; no Kafka publisher/consumer or customer financial
  transfer workflow exists yet.
- Dedicated local Compose project `credify-dev`, loopback 55432/56379, generated
  ignored `.env`, configuration and real persistence tests.
- Flutter source and 19 tests preserved. No Flutter API client has been added.
- Stage 3A identity is implemented: registration/login/profile/logout, Argon2id,
  normalized contact, hashed opaque access sessions, unverified tier-0 users,
  Redis abuse limits and atomic identity events. Read AUTHENTICATION.md.
  Stage 3B also implements refresh rotation, strict reuse revocation, owned/
  untrusted devices and session management. Their migration was
  `0003_refresh_devices`; current head is `0017_liveness_attempts`.
- Stage 4A is implemented; read backend/docs/KYC.md. Encrypted synthetic BVN/NIN
  collection/consent, masked views/withdrawal, revision-controlled protected demo
  review, audited sensitive access, retention purge and key rotation. No official
  verification is claimed. Reviewer-role tooling is operator-only, audited and
  invalidates old sessions. Never expose KYC keys or operator
  role grants through customer APIs. Local ignored config contains retained keys
  generated/rotated during synthetic-only validation; follow KYC.md to operate it.
- Stage 4B is implemented; read backend/docs/TIERS_AND_LIMITS.md. Explicit Tier
  1/2/3 demo prerequisites/caps, current evidence eligibility, audited tier
  projection, owner `/me/limits` and durable PostgreSQL capacity reservations.
  Login/refresh keep projection/audit/credential changes atomic. Latest full
  results are 189 unit/API, 161 PostgreSQL/Redis integration and 8 synthetic live
  Core cases; see backend/docs/VALIDATION.md.
  No numerical policy/prerequisites are approved: local policy stays disabled,
  and ordinary users remain tier 0. Never copy test arithmetic into policy.
  Withdrawal/rejection/expiry affect current eligibility without waiting for
  purge. Stored User.tier is never financial authorization. RESERVED/UNKNOWN
  capacity carries across Lagos midnight and policy/tier changes. Dispatch
  rechecks eligibility/caps; UNKNOWN cannot dispatch or release. Internal commit
  requires later authoritative core-success proof. No customer financial API,
  Shield or core workflow is supplied by this limit module. All workers must use
  one policy; environment configuration is not a production rollout coordinator.
  Stage 5A mappings/onboarding, Stage 5B owner-scoped `GET /api/v1/accounts/me`,
  and Stage 5C exact-UUID beneficiary references are implemented; see STATUS.md,
  ACCOUNTS.md, BENEFICIARIES.md, TRANSFERS.md and FINERACT_INTEGRATION.md. Stage
  6A has sender-idempotent intent POST/GET routes. Stage 6B has a default-off,
  development-only execution endpoint restricted to loopback Fineract tenant
  `default`; Stage 6C has bounded sender-owned history, safe read-only
  reconciliation for saved candidate receipt IDs, and a loopback-only diagnostics
  report. Stage 6D adds local operations identity, audited grants and a minimal
  case queue. No-reference outcomes remain unresolved without independent
  evidence; the broad admin role is not a financial permission. Read
  backend/docs/OPERATIONS_REVIEW.md before changing this boundary.
- Core contract/runtime/adapter now implemented: read
  `backend/docs/FINERACT_INTEGRATION.md`. Separate core PostgreSQL, verified
  generated TLS, rotated local credentials, NGN cash accounting, synthetic
  accounts and real internal-transfer/duplicate/timeout-result tests. The runtime
  is an official pinned development image, not the 1.16.1 release. The adapter
  is not a customer-facing transfer workflow. No-reference unknown outcomes still
  require a proven reconciliation strategy. Core key reuse does not validate
  changed request payloads; Credify must enforce its own fingerprint.

Read `backend/docs/VALIDATION.md` for current results; never assume counts remain
the same after edits. `backend/` now has its own Git repository, separate from
the parent Flutter repository. Do not claim commits or branches you did not create.

## Product scope and invariants: preserve all of these

1. **Modular monolith.** One FastAPI application with cohesive business modules.
   Do not use Django, split into microservices, or create empty modules just to
   imitate a suggested directory tree.
2. **Internal transfers only.** Credify sender to Credify recipient. Exclude
   NIBSS, NUBAN, sponsoring banks, dummy/mock banks, external transfers,
   deposits/withdrawals, bill payments, airtime/data purchases, referrals,
   offline Bluetooth/SMS and QR payments. Unit-test doubles for Fineract are
   allowed; a fake financial backend presented as a real integration is not.
3. **Fineract owns financial truth.** Credify PostgreSQL stores users, workflow,
   mappings, security and events. No independently mutable account balance or
   second ledger. Never access Fineract database tables directly.
4. **Decimal money.** Accept canonical decimal strings or validated minor units;
   use Decimal internally, explicit NGN currency and currency precision rules.
   Reject nonfinite, negative, zero, excessive scale and excessive range amounts.
   Do not let JSON float parsing silently lose precision.
5. **No false KYC claims.** BVN/NIN are self-declared submissions pending review.
   Administrator demo approval is not a government/provider check. Keep a future
   authorized provider boundary possible without integrating one now.
6. **Synchronous authorization.** API/database enforce session ownership, account
   state, tiers, limits and emergency lock. Kafka delivery or a Flutter control
   must never determine whether an outgoing operation is allowed.
7. **Ambiguous financial outcomes remain ambiguous.** A timeout, connection reset
   or unexpected upstream response can occur after execution. Persist an unknown
   or reconciliation-needed state and investigate. Never blindly resend a
   money-moving request or turn a timeout into a definitive failure.
8. **Required verification fails closed.** Failed, expired, unavailable or
   inconclusive assessment cannot release a protected transfer. Bind challenges
   to the authenticated user and exact transfer details. Consume atomically.
9. **Liveness is not face matching.** A live stranger can pass anti-spoofing.
   Do not describe that as account-holder identity confirmation. Document which
   additional authenticated factor is required; do not silently treat
   anti-spoofing alone as sufficient account-holder authentication.
10. **Safe data.** No passwords, OTPs, tokens, full BVN/NIN, raw biometrics or
    unreviewed personal data in logs or Kafka events. Generic JSONB is not a
    redaction mechanism. Use explicit allowlisted event schemas.

## Source layout and conventions

Work under `backend/`. Current entry point is
`uvicorn app.main:create_app --factory`; there is no module-level `app` object.
Do not change this accidentally in runbooks or containers.

| File or folder | Purpose |
| --- | --- |
| `app/main.py` | App factory, resource lifespan and request/error logging |
| `app/core/config.py` | Environment settings; secrets wrapped and explicit |
| `app/core/errors.py` | Static public ApplicationError and safe response envelope |
| `app/core/logging.py` | JSON formatting with selected metadata only |
| `app/api/router.py` | `/api/v1` root router |
| `app/api/health.py` | `/health/live` and `/health/ready` under that prefix |
| `app/database/base.py` | Shared metadata and constraint naming |
| `app/database/session.py` | Engine/factory; request session without auto commit |
| `app/database/models.py` | Baseline outbox and consumer inbox |
| `app/database/revision.py` | Readiness migration head: update with migrations |
| `app/cache.py` | Redis client with bounded connection/read configuration |
| `migrations/` | Alembic environment and versioned schema |
| `tests/` | Config/HTTP contracts and real service integration tests |
| `scripts/` | Local config, requirements reader, guarded integration test runner |

Add real business modules under `app/modules/<domain>/` with router, schemas,
models and service files when needed. Put Fineract mappings inside
`app/integrations/fineract/`; only that adapter may know Fineract endpoint shapes.
Put a reviewed liveness integration behind its own small interface. Avoid
ceremonial repositories and generic base services unless they clarify real work.

Use one SQLAlchemy Session per request/unit of work. Put business-state changes
and outbox rows in the same `with session.begin()` transaction. The dependency
does not auto-commit. Do not call metadata.create_all at API startup. Introduce
Alembic migrations, test against PostgreSQL, update expected revision, and run
alembic check. Never rewrite an already-used migration to hide schema drift.

Keep API handlers thin. Validate request shape in Pydantic, apply business rules
in services, map upstream errors to static public messages, and enforce object
ownership on list/detail endpoints. Never return raw Fineract errors to Flutter.

## Environment findings to recheck when relevant

- Credify: `/home/deji/dev_ops/credify`.
- StreamForge: `/home/deji/dev_ops/streamforge`.
- Fineract source: `/home/deji/dev_ops/fineract-lab/fineract`.
- Fineract source described as `1.15.0-524-gef8ae79d4e`, not a released runtime
  pin. Its default PostgreSQL config requested postgres:18.3 on host 5432.
- No running Fineract container or cached Fineract image was found.
- Host 5432/6379 and loopback 5433 belong to other projects. Do not stop/reuse
  their databases or inspect their secret environments.
- Minikube context was selected, API `192.168.49.2:8443` unreachable, minikube
  container stopped. No live Kafka/CRD/operator version was verified.
- StreamForge source Kafka CRs use `kafka.strimzi.io/v1`, namespace `kafka`,
  cluster `streamforge-kafka`, node pool `dual-role`, one broker/controller,
  persistent 1 Gi JBOD, replication/ISR 1, internal plaintext 9092 listener.
- Its README's bootstrap is
  `streamforge-kafka-kafka-bootstrap.kafka.svc:9092`. This is in-cluster DNS, not
  a verified address for a host process. Check advertised broker reachability;
  blindly port-forwarding only bootstrap does not solve broker metadata routing.
- Chart `appVersion` does not identify Strimzi/Kafka version. Actual installed
  CRDs and operator image must be inspected before any Credify manifests.
- Initial machine capacity: about 3.9 GiB available RAM, disk 91% used. Avoid
  simultaneous Kafka/Java builds or large speculative image downloads.
- Credify's test API and supporting containers were stopped after validation;
  local configuration/volume remain. Check `docker compose ps` before assuming.

Keep StreamForge read-only. Do not start minikube, switch cluster context, alter
listeners or apply infrastructure as an incidental part of adapter coding.
If infrastructure changes are the selected authorized task, first establish
their exact targets, resource impact and teardown procedure.

## Commands and verification discipline

From `backend/`:

```sh
uv sync --locked
python3 scripts/init_local_env.py
docker compose up -d --wait
uv run --locked alembic upgrade head
uv run --locked ruff check .
uv run --locked ruff format --check .
uv run --locked pytest -m 'not integration and not fineract'
uv run --locked alembic check
uv run --locked python scripts/test_integration.py
```

The integration helper creates `credify_test` on this dedicated local server;
it does not modify the `credify_app` schema. Migration tests are destructive
inside that test database. Never point them at application/live data. Redis
checks create/delete a random namespaced key only; no FLUSHDB. Existing schema
checks do not prove customer/transfer correctness that has not been implemented.

API smoke test:

```sh
uv run --locked uvicorn app.main:create_app --factory --host 127.0.0.1 --port 8000 --no-access-log
# In a second terminal:
curl --fail http://127.0.0.1:8000/api/v1/health/live
curl --fail http://127.0.0.1:8000/api/v1/health/ready
```

Only run `flutter analyze` and `flutter test` when Flutter changes or an actual
cross-client contract concern justifies them. Do not regenerate screenshots for
backend-only changes. Keep heavy builds and broad retesting purposeful.

Do not upgrade dependencies casually. Use the lockfile. Investigate deprecations
with official documentation before changing versions. Never add pass statements,
fake success endpoints, fake liveness booleans or production fallback test doubles.

## Task cards: execute one bounded card at a time

### 2A — Verify Fineract runtime and API contract

Read the audit and local Fineract agent/security guidance. Inspect source and
official docs for a reproducible selected version; distinguish the local commit
from a release. Record actual source links/commit and endpoint definitions.
Identify tenant header, authentication, office, currency, savings product and
accounting settings, customer/account lifecycle and financial-transfer API.
Investigate actual support for external IDs/idempotency and lookup of the exact
submitted transfer. Verify that lookup can resolve timeout-after-submit and
crash-after-submit without unsafe recipient/amount/date heuristics. If it cannot,
document the safe blocked/review outcome; do not assert an unsupportable guarantee.

Deliver `backend/docs/FINERACT_INTEGRATION.md`: chosen version, separate database,
nonconflicting ports, resources, required configuration, endpoint contracts,
transfer correlation/recovery capability, exact next setup commands and unknowns.
No deployment or financial feature is required for this research card. Gate:
every version-specific assertion has source evidence; uncertainties are explicit.

### 2B — Isolated Fineract development runtime and demo configuration

Use the reviewed 2A contract. Recheck resources and port conflicts. Configure
Fineract and its database separately from Credify application PostgreSQL. Keep
credentials out of source and seed only development data. Document tenant,
office, NGN savings product, accounting configuration and activation/approval.
Do not enable debug ports publicly. Produce reproducible start/check/stop
commands and evidence of the running version. Gate: real Fineract API access
and two eligible development savings accounts, with teardown limited to Credify.
If capacity or configuration blocks this, leave a clear runtime blocker.

### 2C — Core Banking Adapter and genuine integration tests

Implement typed client/account mappings, account reads, balances, and internal
transfer submission/lookup supported by the reviewed version. All Fineract HTTP
mapping lives inside the adapter. Configure timeouts and verified TLS appropriately;
never globally disable certificate checking. Do not retry money-moving POSTs.
Classify definite pre-submit failure versus uncertain outcomes conservatively.
Map malformed/unknown responses to safe errors and retain recoverable metadata.
Gate: mocked contract/failure tests plus separately marked real client/account/
internal-transfer tests against the dedicated demo runtime. No claim of a real
integration based only on mocked HTTP responses.

### 3A — Identity schema, registration and login

Add users, credentials, profile basics and sessions with migrations. Use a modern
password hash such as reviewed Argon2id configuration. Normalize unique login
identifiers, validate limits, use generic login failures and rate-limit attempts.
No implicit administrator role from client input or first-user registration.
Create durable identity state and safe outbox intents atomically. Define a
consistent authentication transport for Flutter. Gate: registration/login,
duplicate identities, wrong credentials, inactive account, safe logs/errors and
database constraints tested. Do not expose an unrestricted customer listing.

### 3B — Refresh rotation, revocation, authorization and devices

Store refresh/session credentials safely, rotate and detect reuse, expire/revoke
sessions, authenticate protected routes, and implement current-user profile.
Register devices under the authenticated owner; define what device trust means
without pretending an arbitrary client device ID is hardware attestation. Gate:
refresh replay, revoked/expired session, cross-user ownership and abuse tests.
Document revocation behavior that Emergency Lock will later enforce.

### 4A — Self-declared KYC submissions and protected review

Collect BVN/NIN shape, legal name, DOB and explicit consent only for the approved
demo workflow. Encrypt sensitive fields using externally supplied configuration,
mask API responses, restrict administrator review, avoid raw identity data in
logs/events and define retention/key rotation. Statuses may include NOT_SUBMITTED,
SUBMITTED, UNDER_REVIEW, APPROVED_BY_ADMIN_FOR_DEMO and REJECTED. Define legal
transitions and resubmission rules. Gate: validation, consent, authorization,
masking, encryption and review transitions tested. No official verification claim.

### 4B — Tier policy and server-side limit service

Implemented. Read TIERS_AND_LIMITS.md and tests/test_tier_policy.py plus
tests/integration/test_tiers.py before changing it. The original gate below is
met as an internal foundation; policy remains disabled pending explicit demo
choices. No financial workflow enforcement is claimed until Stage 6 integration.

Implement Tier 1/2/3 assignment and prerequisites from the approved demo policy.
Use configurable, explicitly labelled demo limits; do not invent legal limits.
Define per-transfer and daily limits, applicable timezone/day boundary and which
pending/unknown workflows reserve capacity. Design concurrent reservation so two
requests cannot each spend the same remaining daily allowance. Gate: boundary,
concurrency, state transition and tier-change tests. UI tier text is never the
source of authorization.

### 5A — Durable core mappings and safe synthetic onboarding

Next bounded task. Read FINERACT_INTEGRATION.md and the existing adapter/tests.
Do not start by exposing balances, searching all customers or granting financial
access. Establish the ownership and interrupted-operation contract first.

1. Recheck actual pinned-core client/account creation and exact lookup behavior.
   Inspect supported external reference fields, uniqueness scopes, idempotency
   and status/activation reads. Prove any recovery claim with focused adapter and
   opt-in live synthetic tests. Never guess that creation has transfer semantics.
2. Model unique Credify user ↔ tenant/client and owned savings-account references.
   Include currency/product/office and a clear onboarding state/revision. Store
   request intent before upstream calls. Enforce uniqueness and ownership in
   PostgreSQL; do not accept arbitrary customer-supplied core IDs.
3. Define small permitted transitions for create/approve/activate and interrupted
   work. Persist returned references and safe outbox intent atomically. With an
   ambiguous response, use proven exact lookup or persist UNKNOWN/manual review.
   Never silently create a second client/account. Do not use name/date/amount
   heuristics or direct Fineract database access.
4. Apply current user/session eligibility and synthetic-demo scope at initiation.
   Policy is still disabled unless the user explicitly supplies demo choices;
   do not bypass required eligibility to make a smoke test pass. Internal test
   fixtures can configure their own clearly marked arithmetic policy.
5. Verify migration constraints, cross-owner denial, duplicate/concurrent intent,
   rollback, partial lifecycle failure, timeout-after-create, and crash/restart
   recovery. Label mocked versus real-core evidence. Document any unresolved
   recovery path and keep it blocked rather than fabricating success.

Gate: durable owned references and a tested recoverable or safely blocked
onboarding state. Preserve synthetic scope, backend-only credentials and the
adapter boundary. Update status/validation and stop at a reviewable checkpoint;
account read API and beneficiaries belong to the following separate tasks.

### 5B — Owned account and wallet views

Use 5A's established owned mappings. Expose safe account/balance reads through
the core adapter; never use a mutable application balance or silent zero fallback.
Keep currency explicit and API amounts decimal strings. Distinguish core ledger
history from application workflow history, and test unavailable/malformed core
responses plus cross-owner access. Do not expose raw upstream errors or customer
directory searches. Update docs and complete checks before moving to 5C.

### 5C — Internal beneficiaries

Add owner-scoped references to eligible Credify recipients only. Choose a
privacy-preserving exact recipient lookup contract before exposing a directory.
Check ownership and recipient state on use, not only when saved. Test duplicate,
self/invalid/ineligible recipient and cross-owner access. No external bank,
airtime/data/referral or other excluded payment integration.

Original Stage 5 requirements, retained as the combined scope:

Durably map Credify users to Fineract clients/savings accounts. Model partially
completed onboarding and avoid duplicate upstream creation after timeouts.
Expose safe account/balance views from Fineract and clearly distinguish workflow
history from financial ledger history. Add internal beneficiary ownership and
recipient lookup without leaking customer directories. Gate: mapping uniqueness,
failed/ambiguous onboarding, eligibility, currency, cross-user access and account
read failure tests. Never silently return a zero balance on dependency failure.

### 6A — Transfer contract, state machine and durable idempotency — implemented

`POST /api/v1/transfers` accepts a saved beneficiary UUID, decimal-string NGN
amount and sender-owned UUID idempotency key. `GET /api/v1/transfers/{id}` is
sender-scoped. Canonical amount/payload fingerprints distinguish identical
replays from changed-payload conflicts; concurrent identical calls create one
workflow. Migration `0008_transfer_intents` persists the `CREATED` intent and safe
outbox event. Stage 6A itself does not call Fineract or move money. See
`backend/docs/TRANSFERS.md` and validation evidence.

### 6B — Financial execution and uncertain-outcome recovery — local synthetic only

`POST /api/v1/transfers/{id}/execute` requires password reauthentication and is
disabled by default. Settings permit it only in development; its adapter also
requires HTTPS loopback and Fineract tenant `default`. The demo limit policy must
also be explicitly configured. Migration `0010_transfer_execution` adds
SUBMITTING, OUTCOME_UNKNOWN, SUCCEEDED and REJECTED states, an immutable Core
request snapshot/fingerprint, receipts and an execution lease. Recheck both users,
session, lock state, beneficiary, eligibility and READY mappings under ordered
locks. Reserve capacity and commit the dispatch claim/outbox before any Core POST.
Release an UNKNOWN reservation only for the adapter's typed definite rejection;
keep it when outcomes are ambiguous. Validate sender, recipient, amount, currency,
date, description and reversal state from the Core transfer read before committing
success/capacity/event atomically. Lost-response recovery replays only the exact
saved request with the same Core key, never a changed payload or new key. Live
pinned-Core testing confirms a committed response-lost retry returns the original
detail ID without duplicate balance movement. The orchestration integration tests
use PostgreSQL and a fake adapter; there is no production execution mode. Broader
Shield/Emergency Lock and transfer-bound risk challenges remain future work.

### 6C — Reconciliation and transaction history

**Workspace implementation update:** bounded sender-owned history and
sender-triggered read-only verification of a saved candidate Core detail ID are
implemented. Migration `0011_transfer_receipt_recovery` stores candidate IDs
separately from verified receipts. The route never submits a Core command and
only marks success after exact receipt verification. Do not repeat this work.
Unknown outcomes with no saved receipt ID remain blocked. Stage 6D defines the
operations review policy, separate local duty grants and an audited minimal case
queue; see `backend/docs/OPERATIONS_REVIEW.md`. No adjudication route exists.
Do not infer success from amount/date or release UNKNOWN capacity without proof.
The broad `admin` role has no case access. The bounded customer history and
known-candidate read-only recovery are covered by Stages 6C above and tests in
`backend/tests/integration/test_transfer_intents.py`.

### 7A — Durable Shield settings and Emergency Lock

Implement ownership-protected settings and server-enforced Emergency Lock.
Apply restrictions synchronously, specify session revocation/restriction, and
publish only after durable commit. Define lock/unlock authentication and races
with in-flight transfers. Gate: blocked outgoing operations even when Kafka is
down or Redis state is missing; no unsafe client-controlled unlock.

**Workspace implementation update:** the bounded Stage 7A activation slice is
implemented. `POST /api/v1/me/emergency-lock` requires a current password, sets
the durable restriction, revokes all session families and writes an event in one
transaction. Core dispatch holds user locks during submission so activation
serializes with an in-flight call. No unlock endpoint exists without an
independently verified recovery process. Ownership-protected settings for the
remaining Shield controls are now persisted by migration `0013_shield_settings`.
Enabled controls block Core dispatch until their rules and trusted verification
paths exist; do not claim those rules are implemented.

**Stage 7B rule configuration update:** optional Night Guard local hours and a
large-transaction NGN threshold are stored with validated full settings updates.
The evaluator handles midnight and inclusive threshold boundaries, with no
authorization side effects. No numerical defaults were invented. All enabled
controls remain blocked in the execution path. Read
`backend/docs/SHIELD.md`. Transfer-bound assessment and detail confirmation
metadata are implemented. They never grant execution; the remaining risk rules,
trusted verifier and authorization integration are still pending.

### 7B — Explainable risk rules and transfer-bound challenges

Night Guard handles configured local hours including midnight. Large Transaction
Shield uses configured thresholds. Double Check requires explicit confirmation
bound to recipient and amount. Location Guard treats location as spoofable risk
input. Scam Alert uses modest rule-based warnings/restrictions. Adaptive rules
compare amount to that user's sufficiently reliable history, not only a global
threshold; define cold-start behavior and avoid unstable averages/outliers.

Persist decisions and challenge metadata; use short-lived Redis state only where
loss cannot bypass a required decision. Bind challenge to user, transfer, amount,
currency, recipient, expiry and verification policy. Gate: boundary/cold-start
tests, changed-detail invalidation, expiry, replay, concurrent consumption,
unavailable verifier and insufficient-factor failures. Keep execution blocked
until an approved trusted verifier path is actually connected.

### 8A — Review and select an open-source liveness component

Evaluate candidates such as Silent-Face-Anti-Spoofing without presuming approval.
Use primary sources for repository licence, model-weight licence/provenance,
dependencies, runtime, supported platforms, maintenance and security limitations.
Do not assume weights share the code licence. Record selection or unresolved
licence/security blockers in `docs/LIVENESS_EVALUATION.md`. Gate: a reviewable
selection, bounded inference design and accurate anti-spoofing versus matching
capability. Do not download large weights before this review.

### 8B — Trusted assessment and secure capture lifecycle

Integrate the selected provider behind an interface. Validate server-side media
type/content, decode size, upload bounds and inference limits. Enforce challenge
expiry and atomic consumption. Never accept `is_live=true` from Flutter as proof.
Do not retain media beyond documented need. State the additional factor required
for account-holder authentication; do not equate a live face with identity.
Gate: expired/replayed/failed/inconclusive/provider-unavailable challenges,
oversized/malformed media, retention and no biometric leakage tests.

### 9A — Verify Kubernetes and add Credify-only Kafka resources

Reinspect actual StreamForge sources and running CRDs/operator/listeners/storage.
Report findings before changing manifests. Select reuse versus separate cluster
from capacity/isolation evidence. No broad StreamForge changes. Define Credify
topics/access policy and actual runtime-reachable bootstrap/broker addresses.
Secrets stay outside committed manifests. Gate: compatible manifests and exact
apply/verify/test/teardown commands scoped to Credify, with live evidence if
deployment is authorized and feasible. Do not invent Kafka/Strimzi versions.

### 9B — Versioned events and transactional outbox publisher

Use confluent_kafka.Producer only. Envelope: event_id, event_type, event_version,
occurred_at, aggregate_type, aggregate_id and explicitly safe payload. Stable
entity key where ordering is required. Implement delivery callbacks, bounded
retry/backoff and shutdown flush. Mark published only after confirmed delivery.
Claim work safely across publishers; document ordering constraints and crash
windows. Gate: broker unavailable, delivery failure, crash after acknowledgement,
duplicate publication, bounded retries and no sensitive payload/logs. No direct
publish in place of atomic business-state/outbox writes.

### 9C — Idempotent consumers, retries/DLQ, audit and notifications

Use confluent_kafka.Consumer only. Explicit groups, manual offset policy and
graceful shutdown. Commit the inbox marker atomically with a database side
effect, then commit Kafka offset. External effects need their own idempotency
or delivery workflow; an inbox marker alone cannot make email delivery exactly
once. Define poison-message/retry/DLQ routing, bounded attempts and safe payloads.
Gate: duplicate delivery, crash before/after database commit, offset failures,
malformed/unknown schemas and DLQ recovery. Never depend on consumers to enforce
Emergency Lock, authorize transfers or maintain authoritative balances.

Initial topics may cover identity, KYC, account/wallet, transfer, security, risk,
device, notification and audit. Funding/payment are future-only. No referral
topics. Create only domains actually used by implemented features.

### 10 — Hardening and reproducible demonstration

Review authorization, privacy, secrets, rate limits, concurrency, dependency
failure and operational recovery. Document backup/restore and unresolved risks.
Demonstrate two registered users mapped to separate Fineract accounts, an
internal transfer, duplicate request suppression, uncertain-outcome recovery,
balance/history authority, honest KYC statuses, Shield challenge enforcement,
and outbox/consumer recovery. Gate: repeatable runbook and meaningful tests,
with every missing dependency clearly identified. No production-readiness claim.

### F — Flutter integration (separate approved client tasks)

After an API feature is tested, connect one journey at a time. Start with a small
typed network client, backend URL configuration, errors/request IDs and secure
session handling; do not add identity numbers to routes or logs. Connect auth,
profile/KYC, account views and internal transfers in that order. Use backend
tier/security decisions. Replace BVN/NIN official-verification wording with
collection/review wording. Keep previews explicitly samples, and keep excluded
product features unavailable. Never connect a success animation as proof of
financial completion. Run Flutter analysis/tests for each client change.

## Suggested API contract areas (proposals, not existing routes)

Keep `/api/v1`. Only the two health routes currently exist. Future coherent
areas include `/auth`, `/me`, `/devices`, `/kyc/submissions`, protected admin
review, `/accounts`, `/beneficiaries`, `/transfers`, `/shield` and transfer-bound
`/challenges`. Agree request/response schemas before Flutter integration.
Document authentication, idempotency header, ownership, pagination, decimal
serialization and error/status mapping. Do not generate placeholder endpoints
for all areas at once.

## Required end-of-task report

```text
Task completed: <one task card and resulting behavior>
Changed files: <short relevant list>
Verification: <actual commands and results; identify mocks/skips>
Remaining limitation or blocker: <specific, or none for this task>
Next task: <one exact card and first action>
Checkpoint updated: backend/docs/STATUS.md and backend/docs/VALIDATION.md
```

Never replace evidence with phrases such as "should work" or "production-ready".
The goal is a small verified increment that another model can safely continue.
