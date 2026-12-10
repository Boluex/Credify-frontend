# Credify repository and environment audit

Inspected 6 December 2026. This is an observation of this machine, not a claim
that any external integration is working. Recheck runtime state before reuse.

## Requirements inspected

- `backend/Credify_Backend_Project_Brief.docx` (version 1.0, 4 December 2026).
- `backend/Credify_Codex_Backend_Implementation_Prompt.docx`.
- Root README, frontend implementation/validation reports, Flutter app state,
  verification policies, project manifest and source tree.

The documents agree on Python/FastAPI, SQLAlchemy 2.x/Alembic, Credify PostgreSQL,
Redis, Fineract's authoritative ledger, Kafka on Kubernetes using confluent-kafka,
internal Credify transfers only, and self-declared KYC. Fineract's database must
be separate. Neither liveness nor an administrator's demo approval proves legal
identity. External banking, referrals, airtime/data payments and offline payments
are excluded from the initial backend.

## Workspace

Credify is `/home/deji/dev_ops/credify`. At inspection, `backend/` contained only
the two Word documents. Flutter is a design implementation, with explicit
unavailable service boundaries and sample previews. It has no network client,
authenticated session, real balance, camera capture or liveness integration.
Its UI includes product concepts outside the new backend scope. Preserve the
designs, but do not connect those concepts as part of the internal-transfer MVP.
The frontend's BVN verification wording will need revision when collection is
connected; never relabel a self-declared submission as government verification.

There is no Git repository at Credify or its parents. Do not claim commits,
branches or a clean Git diff. No applicable `AGENTS.md` existed in this workspace
or its ancestor directories at inspection.

## StreamForge findings (read only)

Located `/home/deji/dev_ops/streamforge` and inspected:

- `stream_helm/templates/kafka/kafka-cluster.yaml`.
- `stream_helm/templates/kafka/{playback,search,recommendation,watch-history}-topic.yaml`.
- `stream_helm/Chart.yaml`, `values.yaml`, `config.yaml`.
- `load-testing/README.md` and the repository's YAML references to Strimzi.

The Helm chart is `stream-helm`, chart version `0.1.0`. Its `appVersion: 1.16.0`
is chart metadata, **not** evidence of a Kafka or Strimzi operator version.
Kafka resources use `kafka.strimzi.io/v1`. Namespace `kafka`, Kafka cluster
`streamforge-kafka`, node pool `dual-role`, one combined broker/controller.
Storage is JBOD with a 1 Gi persistent claim and `deleteClaim: false`.
Listener `plain` is internal, port 9092, TLS disabled. Replication factors and
minimum ISR are 1. The topic and user entity operators are enabled. Existing
topics have 3 partitions, replication factor 1, retention 604800000 ms.
No operator installation/version pin was found in the inspected files. The
Kafka CR does not pin a Kafka version. Do not infer either version.

The load-test README documents in-cluster bootstrap
`streamforge-kafka-kafka-bootstrap.kafka.svc:9092`. This is a source-level
configuration finding, not a verified reachable service. Do not put that address
into a host-run FastAPI environment. Bootstrap port forwarding alone is usually
insufficient when advertised broker addresses remain internal; inspect metadata
and listeners before selecting an external access method.

Current kubectl context: `minikube`; other configured context: `jane-context`.
Bounded namespace and Kafka resource queries failed: `192.168.49.2:8443` returned
`no route to host`. The Docker `minikube` container is stopped (exit 137).
Actual installed CRDs, operator image/version, topics, services, secrets and
capacity could not be verified. Do not switch contexts, start minikube, or change
StreamForge resources on the basis of this audit alone. Some StreamForge CDN
cache directories are unreadable; Kafka chart sources were readable.

Decision: retain the Strimzi approach; defer deployment and cluster reuse decision
until cluster access and capacity are established. Prefer Credify-only topics
on a suitable existing development cluster if isolation and capacity allow it.
Do not provision a second Kafka cluster speculatively. No Kafka manifests were
created or applied in this pass.

## Fineract findings (read only)

Source exists at `/home/deji/dev_ops/fineract-lab/fineract`. Git describes HEAD as
`1.15.0-524-gef8ae79d4e`; this is a development commit after a tag, not a pinned
released runtime. Read its `AGENTS.md` and `SECURITY.md`, default compose and
`config/docker/compose/postgresql.yml`.

The default compose extends configuration under `config/docker/`, exposes
Fineract on 8443 (and debug port 5000), and uses separate Fineract env files.
The inspected PostgreSQL compose currently requests `postgres:18.3` and host
port 5432. That host port is already occupied. No Fineract container or Fineract
image was found in the inspected Docker inventory. No Fineract endpoint,
credentials, tenant, product, accounting configuration or account lifecycle was
tested. Do not run this compose unchanged, assume its dependencies are cached,
or copy its example credentials into Credify.

Next stage must select a reproducible Fineract version, inspect its supported
REST API and actual idempotency/reconciliation capabilities, configure a separate
database and nonconflicting ports, and demonstrate an internal account transfer.
Do not assume an external reference or description is a unique idempotency key.

## Resources and local services

Python 3.13.3, uv, Flutter, Docker, psql and kubectl are available. Approximately
15 GiB RAM total, 3.9 GiB available, and 18 GiB disk free (91% disk used) at
inspection. Avoid large image pulls and a Java/Fineract/Kafka build together.
Already cached: `postgres:17-alpine`, `redis:7-alpine`, `python:3.13-slim`.

Existing unrelated services include `fg_postgres` on 5432, `fg_redis` on 6379,
and `launchpad-postgres` on loopback 5433, plus active StreamForge media/CDN
containers. Do not reuse their databases, read their credentials or stop them.
Ports 55432, 56379 and 8000 were unoccupied. Credify's foundation uses its own
Compose project, volumes, database, generated local credentials and loopback
ports 55432/56379. Runtime state and test evidence are in
`backend/docs/STATUS.md` and `backend/docs/VALIDATION.md`.

## Implementation sequence

1. Deliver and test only the foundation: configuration, FastAPI lifecycle,
   safe errors/logging, PostgreSQL sessions, Alembic, Redis, health probes and
   baseline event persistence tables. Preserve Flutter and original documents.
2. Fineract foundation: choose runtime, separate database, tenant/office/NGN
   savings product/accounting, client/account lifecycle, adapter, real tests.
3. Identity and devices; self-declared KYC/review/tiers; account mappings/views.
4. Internal transfers with durable state, idempotency, limits, unknown-outcome
   handling, reconciliation, and atomic state/outbox writes.
5. Shield with synchronous emergency restrictions and transfer-bound step-up.
6. Reviewed open-source liveness adapter; fail closed while unavailable.
7. Restore/inspect Kubernetes access, then Credify Kafka resources, publishing,
   idempotent consumers, retries/DLQ, notifications/audit and hardening.
8. Connect Flutter one tested feature at a time, starting with identity. Preserve
   preview boundaries and clearly mark excluded features unavailable.

The supplied implementation prompt asks for audit review and a checkpoint
between stages. This pass prepares the audit, a limited foundation and a
reviewable continuation pack under the user's request to work on the backend.
It does not proceed to broad feature generation or deploy Fineract/Kafka.
