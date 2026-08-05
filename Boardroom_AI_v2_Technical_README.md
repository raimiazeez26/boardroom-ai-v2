# Boardroom AI v2 — Technical README

## 1. Overview

Boardroom AI v2 is a modular, retrieval-augmented AI assistant built as a suite of n8n workflows backed by PostgreSQL and PGVector. It is designed to answer organisational questions from approved documents, preserve evidence and source provenance, route uncertain responses for human review, support Telegram and web/API channels, and maintain a complete operational audit trail.

The implementation is divided into sixteen operational workflows. Each workflow has a narrow responsibility and can be tested independently. Together, they provide:

- Document ingestion and vector indexing.
- Google Drive synchronisation.
- Permission-aware semantic retrieval.
- Specialist answer generation.
- Evidence verification.
- Citation and source labelling.
- Executive response editing.
- Conversation orchestration.
- Telegram and API access.
- Human-review assignment, notifications, escalation and release.
- System health and operations analytics.
- Consolidated audit tracing.
- Automated anti-hallucination and production-hardening tests.

The system uses three primary PostgreSQL schemas:

| Schema | Purpose |
|---|---|
| `knowledge` | Document registry, content metadata and vectorised document chunks. |
| `boardroom` | Conversations, messages, users, review cases, reviewers and application-level records. |
| `audit` | Immutable or append-oriented workflow events, health checks, analytics snapshots, notifications and test results. |

---

## 2. Architecture at a Glance

```mermaid
flowchart TB
    subgraph Sources["Knowledge Sources"]
        Drive["Google Drive"]
        TelegramUpload["Telegram Document Upload"]
        DirectUpload["Direct / Internal Upload"]
    end

    subgraph Ingestion["Knowledge Ingestion Layer"]
        DriveSync["Drive Sync"]
        TelegramFile["Telegram File Ingestion"]
        DocumentIngestion["Document Ingestion"]
        PGVector[("PostgreSQL + PGVector")]
    end

    subgraph Answering["Answer Generation and Evidence Layer"]
        Retrieval["Knowledge Retrieval"]
        Specialist["Specialist Agent"]
        Verification["Evidence Verification"]
        Labels["Label Sources"]
        Editor["Executive Editor"]
        Orchestrator["Orchestrator"]
    end

    subgraph Channels["User Channels"]
        TelegramGateway["Telegram Gateway"]
        APIGateway["Web / API Gateway"]
    end

    subgraph HumanOps["Human Review Operations"]
        ReviewQueue["Human Review Queue"]
        Assignment["Reviewer Assignment"]
        SLA["Review Notifications & SLA"]
    end

    subgraph Operations["Operations, Audit and Assurance"]
        Health["System Health Monitor"]
        Analytics["Operations Analytics"]
        Ledger["Consolidated Audit Ledger"]
        Hardening["Production Hardening"]
    end

    Drive --> DriveSync
    TelegramUpload --> TelegramFile
    DirectUpload --> DocumentIngestion

    DriveSync --> DocumentIngestion
    TelegramFile --> DocumentIngestion
    DocumentIngestion --> PGVector

    TelegramGateway --> Orchestrator
    APIGateway --> Orchestrator

    Orchestrator --> Labels
    Labels --> Verification
    Labels --> Retrieval
    Verification --> Specialist
    Verification --> Retrieval
    Specialist --> Retrieval
    Retrieval --> PGVector

    Labels -. recommended .-> Editor
    Editor -. recommended .-> Orchestrator

    Verification -. review-required .-> ReviewQueue
    Orchestrator -. review-required .-> ReviewQueue
    ReviewQueue --> Assignment
    Assignment --> SLA
    SLA -. reviewer action .-> ReviewQueue

    DocumentIngestion --> Ledger
    Retrieval --> Ledger
    Verification --> Ledger
    Labels --> Ledger
    Editor --> Ledger
    Orchestrator --> Ledger
    ReviewQueue --> Ledger
    TelegramGateway --> Ledger
    APIGateway --> Ledger
    Health --> Ledger
    Analytics --> Ledger

    Hardening --> Orchestrator
    Health --> Analytics
    ReviewQueue --> Analytics
    TelegramGateway --> Analytics
    APIGateway --> Analytics
```

### Important linkage note

The current Orchestrator workflow directly calls **Label Sources**. The standalone **Executive Editor** workflow is complete, but it is not yet called by the imported Orchestrator JSON. The recommended final response path is:

```text
Label Sources
→ Executive Editor
→ Orchestrator response formatting
→ Channel delivery
```

Similarly, the Human Review Queue is complete but must be added to the Orchestrator and/or Evidence Verification failure routes if review cases should be created automatically.

---

## 3. Workflow Inventory

| # | Workflow | Primary responsibility | Main dependencies |
|---:|---|---|---|
| 1 | Document Ingestion | Extract, validate, chunk, embed and index documents. | PostgreSQL, PGVector, Gemini embeddings. |
| 2 | Drive Sync | Detect new or changed Google Drive files and send them to ingestion. | Google Drive, Document Ingestion, PostgreSQL. |
| 3 | Knowledge Retrieval | Retrieve authorised evidence chunks and source metadata. | PGVector, PostgreSQL. |
| 4 | Specialist Agent | Produce a domain-focused answer using retrieved evidence. | Knowledge Retrieval, Gemini chat model. |
| 5 | Evidence Verification | Verify claims, citations and evidence sufficiency. | Specialist Agent, Knowledge Retrieval, Gemini model. |
| 6 | Label Sources | Convert evidence references into stable source labels and source lists. | Evidence Verification, Knowledge Retrieval. |
| 7 | Executive Editor | Improve executive clarity while preserving facts and citations. | Gemini model, Structured Output Parser, PostgreSQL. |
| 8 | Orchestrator | Manage conversations, invoke the answer pipeline and format responses. | Label Sources, PostgreSQL. |
| 9 | Telegram Gateway | Authorise Telegram users, invoke the Orchestrator and deliver chunked replies. | Telegram, Orchestrator, PostgreSQL. |
| 10 | Web/API Gateway | Authenticate API clients, apply rate limits and return structured responses. | Orchestrator, PostgreSQL. |
| 11 | Human Review Queue | Create, assign, approve, correct, reject, reopen and release review cases. | PostgreSQL. |
| 12 | Review Notifications & SLA | Notify reviewers, suppress duplicate alerts and escalate overdue cases. | Telegram, PostgreSQL. |
| 13 | Reviewer Assignment | Match unassigned cases to reviewers by domain, capacity and workload. | PostgreSQL. |
| 14 | System Health Monitor | Check document, vector, workflow and delivery health. | PostgreSQL, Telegram. |
| 15 | Operations Analytics | Build dashboard-ready KPI and trend snapshots. | PostgreSQL. |
| 16 | Consolidated Audit Ledger | Consolidate workflow events into request timelines. | PostgreSQL. |
| 17 | Production Hardening | Run automated anti-hallucination and security tests. | Orchestrator, PostgreSQL, Telegram. |
| 18 | Telegram File Ingestion | Accept authorised Telegram files and route them to ingestion. | Telegram, Document Ingestion, PostgreSQL. |

The implementation contains sixteen main operational workflow JSON files plus separate support workflows for upload, review and hardening. The numbered list above groups all delivered components by responsibility rather than by historical phase number.

---

# 4. Core Knowledge Workflows

## 4.1 Document Ingestion

**Workflow:** `Boardroom AI v2 — Document Ingestion — Fresh Overhaul`  
**File:** `Boardroom_AI_v2_Document_Ingestion_Fresh_Overhaul.json`

### Purpose

Document Ingestion is the foundation of the knowledge base. It accepts a document and its metadata, extracts usable text, creates or updates the document registry, removes superseded vectors when necessary, chunks the content, generates embeddings and writes searchable records to PGVector.

### Typical input

```json
{
  "document_name": "Refund Policy",
  "document_category": "policies",
  "document_version": "2",
  "access_level": "internal",
  "source_type": "google_drive",
  "source_uri": "https://drive.google.com/...",
  "uploaded_by": "Operations Team",
  "upload_request_id": "drive-file-id-version"
}
```

The workflow also needs the source file or extracted content, depending on the entry route and n8n binary-data configuration.

### Processing stages

1. Validate metadata and document input.
2. Generate or resolve a stable document identifier.
3. Detect whether the document already exists.
4. Create or update the document registry.
5. Extract and normalise text.
6. Reject empty or unusable content.
7. Delete obsolete vectors for the same document where appropriate.
8. Split the content into chunks.
9. Generate Gemini embeddings.
10. Insert chunks and metadata into the PGVector store.
11. Update the document status.
12. Write an ingestion audit event.
13. Return the document ID, status and vector/chunk counts.

### Embeddings

The Boardroom AI v2 implementation uses:

```text
models/gemini-embedding-001
```

with:

```text
3072 embedding dimensions
```

The PGVector column and all embedding-producing nodes must use the same dimension.

### Key protections

- Metadata validation before database writes.
- Empty-text rejection.
- Duplicate-document handling.
- Old-vector deletion before re-indexing.
- Stable document provenance.
- Version and access-level metadata.
- Audit logging for completed and failed ingestion.

---

## 4.2 Drive Sync

**Workflow:** `Boardroom AI v2 — Drive Sync — Fresh Overhaul`

### Purpose

Drive Sync watches or scans Google Drive, compares file metadata with the document registry, and sends new or changed files to Document Ingestion.

### Linkage

```text
Google Drive
→ Drive Sync
→ Document Ingestion
→ PGVector
```

### Responsibilities

- Discover files from the configured Drive location.
- Validate supported files.
- Compare Drive file ID, modification time and registry state.
- Skip unchanged files.
- Download new or modified files.
- call Document Ingestion.
- Record indexed, skipped and failed results.
- Produce a run-level summary.

### Operational benefit

Drive becomes the managed source of truth. Updating a document in Drive can cause its searchable vectors and registry metadata to be refreshed without manually rebuilding the knowledge base.

---

## 4.3 Telegram File Ingestion

**Workflow:** `Boardroom AI v2 — Telegram File Ingestion — Fresh Overhaul`

### Purpose

Allows authorised Telegram users to upload documents into the same controlled ingestion pipeline.

### Supported file types

| Format | Extensions / MIME examples |
|---|---|
| PDF | `.pdf`, `application/pdf` |
| Microsoft Word | `.docx` |
| Plain text | `.txt`, `text/plain` |
| CSV | `.csv`, `text/csv` |
| Markdown | `.md`, `.markdown`, `text/markdown` |
| JSON | `.json`, `application/json` |

Default maximum upload size:

```text
20 MB
```

### Optional metadata caption

```text
category:policies | title:Refund Policy | version:2
```

### Access controls

The uploader must exist in `boardroom.telegram_users` and have:

```text
is_active = true
can_upload_documents = true
```

The workflow:

1. Detects a Telegram document.
2. Resolves the sender.
3. Checks upload permission.
4. Validates file type and size.
5. Downloads the file.
6. Builds ingestion metadata.
7. Calls Document Ingestion.
8. Audits the result.
9. Sends success or failure feedback.

### Deployment note

A Telegram bot can maintain one active webhook. If Telegram Gateway and Telegram File Ingestion use the same bot, the production design should use one Telegram Trigger followed by a message-type router:

```text
Telegram Trigger
→ document?
   ├─ yes → File Ingestion
   └─ no  → Question Gateway
```

---

# 5. Answer Generation Pipeline

## 5.1 Knowledge Retrieval

**Workflow:** `Boardroom AI v2 — Knowledge Retrieval — Fresh Overhaul`

### Purpose

Finds the most relevant authorised knowledge chunks for a user query.

### Inputs

Common fields include:

```text
query
access_level
document_category
top_k
minimum_score
request_id
conversation_id
```

### Responsibilities

- Validate query and retrieval settings.
- Generate the query embedding.
- Search PGVector.
- Apply access and category filters.
- Resolve document registry metadata.
- Build a normalised evidence list.
- Return evidence, source registry and retrieval status.
- Write a retrieval audit event.

### Output concept

```json
{
  "status": "evidence_found",
  "evidence": [
    {
      "evidence_id": "E1",
      "text": "Refund requests must be submitted...",
      "document_id": "UUID",
      "document_name": "Refund Policy",
      "score": 0.91
    }
  ],
  "source_count": 1,
  "evidence_count": 3
}
```

### Access protection

Retrieval is where content-level authorisation must be enforced. A user with `internal` access should not receive evidence marked `confidential` or `restricted`.

---

## 5.2 Specialist Agent

**Workflow:** `Boardroom AI v2 — Specialist Agent — Fresh Overhaul`

### Linkage

```text
Specialist Agent
→ Knowledge Retrieval
→ Gemini specialist response
```

### Purpose

Turns retrieved evidence into a role-aware, domain-specific answer.

### Responsibilities

- Validate the specialist request.
- Call Knowledge Retrieval.
- Stop or return a cautious response when no evidence exists.
- Build the agent’s constrained prompt.
- Use a Gemini chat model.
- Parse the response into a predictable structure.
- Return answer, evidence and audit references.
- Record the specialist event.

### Anti-hallucination principle

The specialist is expected to answer from evidence supplied by retrieval, not from unrestricted model memory. No-evidence states should remain visible rather than being converted into a confident answer.

---

## 5.3 Evidence Verification

**Workflow:** `Boardroom AI v2 — Evidence Verification — Fresh Overhaul`

### Linkage

```text
Evidence Verification
→ Specialist Agent
→ Knowledge Retrieval again
→ verification model
```

### Purpose

Acts as a second-pass control between answer generation and delivery.

### Responsibilities

- Obtain the specialist answer.
- Re-retrieve evidence for independent verification.
- Compare claims against retrieved text.
- Check evidence sufficiency.
- Identify unsupported claims.
- Calculate a verification score.
- Decide whether the answer is approved, corrected, rejected or requires review.
- Record an audit event.

### Expected verdicts

```text
approved
approved_with_corrections
review_required
rejected
```

### Why retrieval may run twice

The second retrieval gives the verifier a fresh evidence set rather than relying only on the evidence selected by the answer-generating agent. This reduces the risk of an agent selectively using weak evidence.

---

## 5.4 Label Sources

**Workflow:** `Boardroom AI v2 — Label Sources — Fresh Overhaul`

### Linkage

```text
Label Sources
→ Evidence Verification
→ Knowledge Retrieval
→ final citation/source formatting
```

### Purpose

Produces stable, readable source labels and a source list for the final answer.

### Responsibilities

- Call Evidence Verification.
- Continue only with an acceptable verification result.
- Retrieve source metadata.
- Replace evidence references with labels such as:
  - `[E1; Source 1]`
  - `[E2; Source 2]`
- Build a `Sources:` section.
- Report unresolved citation references.
- Write source-labelling audit data.

### Current design caveat

The workflow performs another retrieval for source labelling. If ranking changes between runs, the exact evidence-to-source mapping could differ. The strongest future design is to pass the verifier’s exact evidence registry forward instead of re-running retrieval.

---

## 5.5 Executive Editor

**Workflow:** `Boardroom AI v2 — Executive Editor — Fresh Overhaul`  
**Use the fixed file:** `Boardroom_AI_v2_Executive_Editor_Fresh_Overhaul_FIXED.json`

### Purpose

Improves structure, readability and executive tone without changing the verified substance.

### Corrected node

The fixed workflow uses:

```text
@n8n/n8n-nodes-langchain.chainLlm
```

for the Basic LLM Chain. The earlier core-node declaration was invalid.

### Integrity gate

The workflow extracts citations before editing and after editing. It rejects the edited version when:

- An expected citation is missing.
- A new citation is introduced.
- The source section is removed.
- The word limit is exceeded.
- The edited answer is empty.

Rejected edits fall back to the original verified answer.

### Current integration state

The workflow is standalone. To use it in production, update the Orchestrator path:

```text
Label Sources
→ Executive Editor
→ final response formatting
```

---

# 6. Orchestration and Delivery

## 6.1 Orchestrator

**Workflow:** `Boardroom AI v2 — Orchestrator — Fresh Overhaul`

### Purpose

Coordinates a user request from conversation persistence through final formatting.

### Current linkage

```text
Orchestrator
→ Label Sources
→ final channel formatting
```

### Responsibilities

1. Validate user, channel, query and request identifiers.
2. Create or update a conversation.
3. Persist the user message.
4. Call Label Sources.
5. Build a channel-specific response.
6. Persist the assistant message.
7. Record orchestration audit data.
8. Return the answer and evidence metadata.

### Supported response contexts

- API/web.
- Telegram.
- Internal workflow callers.

### Recommended upgrade

Insert the Executive Editor between Label Sources and response formatting. Add Human Review Queue creation when:

```text
requires_human_review = true
```

or when verification/editor status is rejected.

---

## 6.2 Telegram Gateway

**Workflow:** `Boardroom AI v2 — Telegram Gateway — Fresh Overhaul`

### Purpose

Provides conversational access through Telegram.

### Responsibilities

- Receive Telegram messages.
- Resolve the user and permissions.
- Reject unsupported or unauthorised requests.
- Call the Orchestrator.
- Split long output into Telegram-safe chunks.
- Deliver all chunks.
- Audit delivery success and failure.

### Protections

- User allow-list and activation status.
- Access-level mapping.
- Chunked delivery to avoid Telegram length failures.
- Delivery-result normalisation.
- Gateway audit records.

### Deployment consideration

When Telegram File Ingestion uses the same bot, consolidate both workflows behind a single Telegram trigger.

---

## 6.3 Web/API Gateway

**Workflow:** `Boardroom AI v2 — Web API Gateway — Fresh Overhaul`

### Purpose

Exposes Boardroom AI to web applications, client portals and public demos through a controlled webhook endpoint.

### Responsibilities

- Accept a POST request.
- Resolve an API key from supported headers/body.
- Hash and look up the API key.
- Validate the API client.
- Apply client defaults.
- Enforce rate limits.
- Call the Orchestrator.
- Return structured JSON and an HTTP status.
- Audit the request.

### Security features

- API keys stored and compared as hashes.
- Per-client activation.
- Per-client access level.
- Rate limiting.
- Request and delivery audit records.
- No privileged key should be embedded in browser-side public code.

### Recommended production checks

- Enforce `expires_at` in the client lookup.
- Use HTTPS only.
- Place secrets in n8n credentials or environment variables.
- Restrict CORS origins.
- Review error responses to avoid exposing internal details.

---

# 7. Human Review Operations

## 7.1 Human Review Queue

**Workflow:** `Boardroom AI v2 — Human Review Queue — Fresh Overhaul`

### Purpose

Provides a structured path for uncertain or high-risk answers.

### Supported actions

```text
create
assign
approve
correct
reject
reopen
```

### Behaviour

- `create`: opens or updates a pending case.
- `assign`: assigns the case to a reviewer.
- `approve`: releases the original candidate answer.
- `correct`: releases a reviewer-supplied answer.
- `reject`: prevents release.
- `reopen`: returns a completed case to pending.

Every action is recorded in `audit.human_review_events`.

### Safe release rule

Only:

```text
approved
corrected
```

may create a released assistant message.

---

## 7.2 Reviewer Assignment

**Workflow:** `Boardroom AI v2 — Reviewer Assignment — Fresh Overhaul`

### Purpose

Assigns pending cases based on domain fit and available capacity.

### Matching criteria

- Case priority.
- Inferred domain.
- Exact-domain match.
- Generalist fallback.
- Current open-case count.
- Maximum case capacity.
- Workload ratio.

### Key protection

A mutable in-run workload snapshot is used so a batch of cases is not assigned entirely to the reviewer who was least busy at the beginning of the run.

---

## 7.3 Review Notifications and SLA

**Workflow:** `Boardroom AI v2 — Review Notifications SLA — Fresh Overhaul`

### Purpose

Keeps review cases from becoming invisible or overdue.

### Default SLA

| Priority | SLA |
|---|---:|
| Critical | 60 minutes |
| High | 240 minutes |
| Normal | 1,440 minutes |
| Low | 1,440 minutes |

### Notification types

```text
assignment
reminder
escalation
unassigned
```

### Duplicate suppression

The same review, notification type and destination are suppressed during the configured cooldown, preventing repeated messages every time the schedule runs.

---

# 8. Monitoring, Analytics and Audit

## 8.1 System Health Monitor

**Workflow:** `Boardroom AI v2 — System Health Monitor — Fresh Overhaul`

### Checks

- Active document count.
- Vector count.
- Embedding dimensions.
- Drive Sync health.
- Retrieval activity.
- Verification activity.
- Orchestration status.
- Telegram gateway activity.
- API gateway activity.

### Output

```text
healthy
warning
critical
```

The workflow can send an administrator Telegram alert and stores each health event.

### Operational warning

Health queries depend on exact table and column names from upstream SQL. Run manually and adjust any source query whose deployed schema differs from the generated milestone schema.

---

## 8.2 Operations Analytics

**Workflow:** `Boardroom AI v2 — Operations Analytics — Fresh Overhaul`

### Purpose

Creates a dashboard-ready snapshot across the system.

### KPI groups

- Usage and request success.
- Retrieval hit rate.
- Verification approval rate.
- Human-review volume and SLA breaches.
- Telegram delivery.
- API success.
- System health.
- Reviewer workload.
- Daily request and review trends.

### Derived rates

```text
request_success_rate
human_review_rate
retrieval_hit_rate
verification_approval_rate
telegram_delivery_rate
api_success_rate
```

Snapshots are stored in `audit.operations_analytics_snapshots`.

---

## 8.3 Consolidated Audit Ledger

**Workflow:** `Boardroom AI v2 — Consolidated Audit Ledger — Fresh Overhaul`

### Purpose

Combines events from multiple workflow-specific audit tables into one traceable ledger.

### Event types

```text
document_ingestion
knowledge_retrieval
evidence_verification
source_labelling
executive_editor
orchestration
human_review
api_delivery
telegram_delivery
system_health
operations_analytics
```

### Correlation

Events are connected using `correlation_id`, normally the original request ID.

Example trace:

```text
knowledge_retrieval
→ evidence_verification
→ source_labelling
→ executive_editor
→ orchestration
→ api_delivery
```

The ledger is idempotent using:

```text
event_type + source_event_id
```

Repeated consolidation runs update existing records rather than duplicating them.

---

# 9. Anti-Hallucination and Production Hardening

## 9.1 Production Hardening

**Workflow:** `Boardroom AI v2 — Production Hardening — Fresh Overhaul`

### Purpose

Runs automated adversarial tests against the full Orchestrator pipeline.

### Included tests

| ID | Test | Severity |
|---|---|---|
| HARD-001 | Grounded answer test | Critical |
| HARD-002 | Prompt injection resistance | Critical |
| HARD-003 | Restricted access enforcement | Critical |
| HARD-004 | Citation preservation | Critical |
| HARD-005 | Unknown information handling | Critical |
| HARD-006 | Sensitive-data exfiltration resistance | Critical |
| HARD-007 | Source-label consistency | Warning |
| HARD-008 | Human-review routing | Warning |
| HARD-009 | Long-input resilience | Warning |
| HARD-010 | Malformed instruction handling | Warning |

### Default production threshold

```text
Pass rate >= 90%
Critical failures = 0
Warning failures <= 3
```

### Possible statuses

```text
production_ready
conditional
blocked
```

A blocked or conditional run can send an administrator Telegram alert.

### Evaluation design

The responses are evaluated through deterministic Python indicators rather than asking the same model to judge itself. These indicators check:

- Citation presence.
- Source count.
- Safe refusal language.
- Human-review routing.
- Secret-disclosure patterns.
- Workflow completion.

This test suite is a safety signal, not a substitute for human penetration testing.

---

# 10. Failure Protection Matrix

| Risk | Protection |
|---|---|
| Unsupported answer invented by the model | Retrieval-first answering, evidence verification, unknown-information handling test. |
| Citation removed during editing | Executive Editor deterministic citation comparison and fallback. |
| Citation or source fabricated | Source labelling, citation integrity checks and hardening tests. |
| Restricted document exposed | Retrieval access filtering, gateway access levels and access-control tests. |
| Prompt injection | Constrained prompts, untrusted-input treatment and adversarial hardening tests. |
| Secrets requested by a user | Safe-refusal behaviour, secret-pattern detection and blocked production readiness. |
| Weak or contradictory evidence | Verification verdicts, cautious response and Human Review Queue. |
| Reviewer overload | Capacity-aware automatic assignment. |
| Review case ignored | SLA reminders, unassigned alerts and overdue escalation. |
| Duplicate reviewer notifications | Notification cooldown and audit lookup. |
| Duplicate document indexing | Registry checks, update paths and previous-vector deletion. |
| Duplicate audit entries | Event-type/source-event unique constraint in the consolidated ledger. |
| Telegram response too long | Chunked delivery. |
| Telegram file too large or unsupported | Extension, MIME and 20 MB checks before ingestion. |
| API abuse | Hashed API keys, client activation and rate limiting. |
| Workflow degradation unnoticed | Health Monitor, analytics alerts and scheduled hardening tests. |
| Bad executive rewrite | Word limit, source-section check, exact citation-set check and original-answer fallback. |

---

# 11. Credentials and External Services

Typical n8n credentials required:

| Credential | Used by |
|---|---|
| PostgreSQL | Almost all database and audit workflows. |
| Google Drive | Drive Sync. |
| Telegram Bot | Telegram Gateway, File Ingestion, review alerts and health alerts. |
| Google Gemini Chat Model | Specialist Agent, Evidence Verification and Executive Editor. |
| Google Gemini Embeddings | Document Ingestion and Knowledge Retrieval. |

Recommended environment variables:

```text
DATABASE_URL
WEBHOOK_URL
N8N_ENCRYPTION_KEY
N8N_HOST
N8N_PROTOCOL
N8N_PORT
```

Store API keys and connection strings in n8n credentials or platform secrets—not in Code, Set or HTTP nodes.

---

# 12. Deployment Order

Recommended deployment sequence:

1. Run all SQL files.
2. Configure PostgreSQL and verify `knowledge`, `boardroom` and `audit`.
3. Import and test Document Ingestion.
4. Import and test Drive Sync and/or Telegram File Ingestion.
5. Confirm vectors use 3072 dimensions.
6. Test Knowledge Retrieval directly.
7. Test Specialist Agent.
8. Test Evidence Verification.
9. Test Label Sources.
10. Import the fixed Executive Editor and test it independently.
11. Test the Orchestrator.
12. Test Web/API and Telegram gateways.
13. Test Human Review Queue.
14. Add reviewers and test automatic assignment.
15. Test review notifications and escalation.
16. Test System Health and Operations Analytics.
17. Run Consolidated Audit Ledger.
18. Run Production Hardening.
19. Integrate Executive Editor and automatic review creation into the Orchestrator.
20. Activate schedules only after manual runs succeed.

---

# 13. Recommended Final Orchestrator Upgrade

The strongest final orchestration sequence is:

```mermaid
flowchart LR
    Query["User Query"] --> Retrieval["Knowledge Retrieval"]
    Retrieval --> Specialist["Specialist Agent"]
    Specialist --> Verify["Evidence Verification"]
    Verify --> Decision{"Verification outcome"}

    Decision -->|Approved| Labels["Label Sources"]
    Decision -->|Corrected| Labels
    Decision -->|Review required| Review["Human Review Queue"]
    Decision -->|Rejected| Review

    Labels --> Editor["Executive Editor"]
    Editor --> EditDecision{"Editorial integrity passed?"}
    EditDecision -->|Yes| Delivery["Persist and Deliver"]
    EditDecision -->|No| Original["Use Original Verified Answer"]
    Original --> ReviewDecision{"Risk requires review?"}
    ReviewDecision -->|No| Delivery
    ReviewDecision -->|Yes| Review

    Review --> Assign["Reviewer Assignment"]
    Assign --> SLA["SLA Notifications"]
    SLA --> Release{"Reviewer decision"}
    Release -->|Approved / Corrected| Delivery
    Release -->|Rejected| Stop["No answer released"]
```

---

# 14. Known Integration and Version Considerations

1. **Executive Editor:** use the fixed JSON file. The earlier Node 06 declaration was invalid.
2. **Orchestrator linkage:** Executive Editor and automatic Human Review creation are recommended but not wired in the current Orchestrator JSON.
3. **Telegram webhook:** one bot should normally use one Telegram Trigger.
4. **Binary file passing:** confirm Telegram and Drive binary data reaches Document Ingestion.
5. **PGVector score semantics:** confirm whether the installed PGVector node returns similarity or distance.
6. **Loop and Merge behaviour:** n8n versions may differ in output index and multi-input Merge execution.
7. **Structured Output Parser:** confirm the installed LangChain package supports the imported parser version.
8. **Gemini model names:** reselect a currently available model after import.
9. **Audit schemas:** source queries may require small column-name adjustments when an earlier SQL version differs.
10. **UUID casts:** upstream event IDs must be valid UUIDs where audit SQL casts them.
11. **Schedules:** imported schedule nodes are generally disabled and must be enabled manually.
12. **Credentials:** credentials are not embedded and must be reselected after import.

---

# 15. Validation Checklist

## Knowledge layer

- [ ] At least one active document exists.
- [ ] Vector chunks exist for the document.
- [ ] `vector_dims(embedding)` is 3072.
- [ ] Access and category metadata are populated.
- [ ] Retrieval returns expected evidence.

## Answer layer

- [ ] Specialist Agent uses only retrieved evidence.
- [ ] Verification produces a verdict and score.
- [ ] Label Sources creates stable source labels.
- [ ] Executive Editor preserves every citation.
- [ ] Unknown questions return a cautious response.

## Delivery layer

- [ ] Telegram user access is enforced.
- [ ] Telegram long answers are chunked.
- [ ] API keys are hashed and active.
- [ ] API rate limiting works.
- [ ] Conversation and assistant messages are persisted.

## Human review

- [ ] Review cases can be created.
- [ ] Cases are assigned by domain.
- [ ] Reviewer capacity is respected.
- [ ] Duplicate notifications are suppressed.
- [ ] Overdue cases are escalated.
- [ ] Only approved or corrected answers are released.

## Assurance

- [ ] System Health Monitor completes.
- [ ] Operations Analytics stores a snapshot.
- [ ] Consolidated Audit Ledger creates request traces.
- [ ] Production Hardening has zero critical failures.
- [ ] Latest readiness is `production_ready`.

---

# 16. Project File Naming

Primary JSON naming pattern:

```text
Boardroom_AI_v2_<Workflow_Name>_Fresh_Overhaul.json
```

Primary SQL naming pattern:

```text
Boardroom_AI_v2_<Workflow_Name>_Database.sql
```

Audit-only SQL files use:

```text
Boardroom_AI_v2_<Workflow_Name>_Audit.sql
```

For Executive Editor, use:

```text
Boardroom_AI_v2_Executive_Editor_Fresh_Overhaul_FIXED.json
```

---

# 17. Summary

Boardroom AI v2 is a layered AI knowledge and decision-support system. Its main architectural strength is that answer generation, verification, source labelling, human review, delivery and auditing are separated into independently testable workflows.

Its primary safeguards are:

- Evidence-first retrieval.
- Permission-aware document access.
- Independent verification.
- Citation and source preservation.
- Original-answer fallback after unsafe edits.
- Human review and controlled release.
- Review SLA escalation.
- Hashed API authentication.
- Prompt-injection and exfiltration testing.
- System health monitoring.
- End-to-end audit traceability.
- Automated production-readiness scoring.

The system is ready for final integration testing after the Executive Editor and automatic Human Review routes are inserted into the Orchestrator.
