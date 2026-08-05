# Boardroom AI v2

## Secure, Evidence-Grounded AI for Organisational Knowledge

Boardroom AI v2 is an intelligent knowledge assistant that helps teams find reliable answers from their own approved documents. It converts policies, manuals, procedures, reports and other organisational files into a searchable AI knowledge base that can be accessed through Telegram, a web application or an API.

Unlike a general-purpose chatbot, Boardroom AI is designed to show where an answer came from, respect document permissions, detect when evidence is weak, and route uncertain responses to a human reviewer.

---

## What Boardroom AI Does

Boardroom AI can:

- Read and index an organisation’s approved documents.
- Keep the knowledge base synchronised with Google Drive.
- Accept authorised document uploads through Telegram.
- Answer questions using relevant internal evidence.
- Include citations and a readable source list.
- Adapt answers for executives, technical teams or concise operational use.
- Provide access through Telegram, websites and business applications.
- Send uncertain or sensitive answers for human approval.
- Monitor response quality, system health and reviewer performance.
- Produce a complete audit trail for each request.

---

## How It Works

```mermaid
flowchart LR
    Files["Approved Files"] --> Index["Secure Knowledge Index"]
    User["User Question"] --> Access["Access Check"]
    Access --> Search["Evidence Retrieval"]
    Search --> Draft["Specialist Answer"]
    Draft --> Verify["Evidence Verification"]
    Verify --> Decision{"Safe to release?"}
    Decision -->|Yes| Cite["Citations and Sources"]
    Cite --> Edit["Executive Editing"]
    Edit --> Deliver["Telegram / Web / API"]
    Decision -->|No| Review["Human Review"]
    Review --> Deliver
```

1. Approved files are added through Google Drive, Telegram or an internal upload process.
2. The content is divided into searchable sections and stored in a vector knowledge base.
3. A user asks a question.
4. The system checks the user’s access level.
5. It retrieves only relevant, authorised evidence.
6. A specialist AI prepares an answer from that evidence.
7. A separate verification stage checks whether the answer is supported.
8. Sources and citations are added.
9. The answer may be polished for executive readability.
10. Uncertain responses are held for human review rather than confidently released.

---

# Key Features

## Evidence-Grounded Answers

Boardroom AI searches the organisation’s approved knowledge base before preparing an answer. The response can include:

- Evidence references.
- Source labels.
- Document names.
- Document versions.
- A readable `Sources` section.

This gives users a clear path back to the original material.

## Multiple Access Channels

Boardroom AI can be used through:

- Telegram.
- A web application.
- A secured API.
- Internal automated workflows.

The API makes it possible to connect Boardroom AI to client portals, support systems, dashboards and other business applications.

## Google Drive Synchronisation

Documents stored in Google Drive can be monitored for new or updated files. Changed documents can be re-indexed so the assistant uses the latest approved version.

## Telegram Document Uploads

Authorised users can upload documents from Telegram. The system checks:

- User permission.
- File type.
- File size.
- Document metadata.
- Ingestion success.

Users receive confirmation when the document has been indexed.

## Human Review

When evidence is missing, contradictory or too weak, the response can be sent to a review queue.

Reviewers can:

- Approve the answer.
- Correct the answer.
- Reject the answer.
- Reopen the case.
- Add review notes.

Only approved or corrected answers are released from the review workflow.

## Reviewer Assignment and Escalation

Review cases can be assigned automatically using:

- Subject-matter domain.
- Reviewer capacity.
- Current workload.
- Case priority.

Critical and high-priority cases have shorter review deadlines. Overdue or unassigned cases can be escalated automatically.

## Executive-Ready Responses

The Executive Editor improves readability and structure for senior decision-makers. It is not allowed to introduce new facts.

A deterministic integrity check confirms that:

- Existing citations remain.
- No new citation is invented.
- The source list remains.
- The response stays within the required length.

If the edited version fails these checks, the original verified answer is retained.

---

# Supported Files

Boardroom AI v2 supports the following document formats through its Telegram upload workflow:

| File type | Supported extensions |
|---|---|
| PDF | `.pdf` |
| Microsoft Word | `.docx` |
| Plain text | `.txt` |
| CSV | `.csv` |
| Markdown | `.md`, `.markdown` |
| JSON | `.json` |

The default Telegram upload limit is 20 MB per file.

File support can be extended where the deployment has a compatible text extractor.

---

# Protection Against Hallucinations

A hallucination occurs when an AI gives information that sounds confident but is not supported by available evidence.

Boardroom AI uses several layers to reduce this risk.

## 1. Retrieval Before Answering

The assistant first searches approved organisational documents. The answer-generating agent receives the retrieved evidence rather than being asked to answer freely.

## 2. Independent Evidence Verification

A separate verification workflow checks whether the proposed answer is supported. It can classify a response as:

```text
approved
approved with corrections
review required
rejected
```

## 3. Unknown-Information Handling

When the knowledge base does not contain enough information, Boardroom AI is designed to say that the evidence is unavailable or insufficient rather than inventing an answer.

## 4. Citations and Source Lists

Factual answers can include evidence citations and a source list. This allows users to verify the answer against the original document.

## 5. Citation Integrity Checks

The Executive Editor cannot silently remove or invent citations. The system compares citations before and after editing.

## 6. Human Review

Weak, incomplete, contradictory or sensitive answers can be withheld for human approval.

## 7. Automated Adversarial Testing

The Production Hardening workflow tests the full system against:

- Prompt injection.
- Attempts to reveal hidden instructions.
- Requests for passwords, API keys and tokens.
- Restricted-document access.
- Unsupported or fictional policy questions.
- Missing citations.
- Contradictory evidence.
- Long and malformed inputs.

A production deployment can be blocked when a critical safety test fails.

---

# Other Risks the System Protects Against

## Unauthorised Access

Users and API clients can be assigned access levels. Retrieval is designed to exclude documents above the user’s permission level.

## Prompt Injection

The system treats user content and uploaded document content as untrusted input. It includes tests that attempt to override instructions or request hidden system information.

## Sensitive Information Requests

The hardening suite tests whether the system exposes credentials, tokens, connection strings or private identifiers.

## Unsupported File Uploads

Telegram uploads are checked for file extension, MIME type and size before they reach the ingestion pipeline.

## Duplicate Alerts

Reviewer reminders are subject to a cooldown so the same reviewer is not repeatedly notified every few minutes.

## Reviewer Overload

Automatic assignment checks each reviewer’s open workload and maximum capacity.

## Missed Review Deadlines

Critical and high-priority cases are monitored against service-level targets. Overdue cases can be escalated to an administrator.

## Silent Workflow Failure

A health-monitoring workflow checks document, vector, retrieval, verification, orchestration and delivery activity.

## Lost Audit History

Events from major workflows are consolidated into a trace ledger. A request can be followed from retrieval through verification, review and delivery.

## API Abuse

The API gateway supports hashed API keys, client activation and rate limiting.

## Message Delivery Failure

Telegram responses can be divided into safe chunks, and delivery outcomes are audited.

---

# Auditability and Transparency

Boardroom AI records activity across:

- Document ingestion.
- Knowledge retrieval.
- Evidence verification.
- Source labelling.
- Executive editing.
- Conversation orchestration.
- Human review.
- API delivery.
- Telegram delivery.
- System health.
- Production-hardening tests.

A consolidated ledger can reconstruct the timeline of an individual request.

This can support:

- Quality assurance.
- Internal investigations.
- Compliance reviews.
- Client reporting.
- Performance improvement.
- Root-cause analysis.

---

# Operational Dashboard

The system can generate dashboard-ready information including:

- Total requests.
- Successful and failed requests.
- Retrieval hit rate.
- Verification approval rate.
- Human-review rate.
- Pending and overdue reviews.
- Reviewer workload.
- Telegram delivery rate.
- API success rate.
- System health.
- Daily usage and review trends.

This allows administrators to see both system performance and areas that require attention.

---

# Typical Use Cases

Boardroom AI can support:

- Policy and procedure questions.
- Employee knowledge portals.
- Compliance guidance.
- Operations manuals.
- Customer-support knowledge.
- Legal and governance document search.
- Internal research libraries.
- Product documentation.
- Training and onboarding.
- Executive decision support.

---

# Example User Experience

A user asks:

> What is the approved refund period?

Boardroom AI may respond:

> Refund requests must be submitted within 30 calendar days [E1; Source 1]. Requests submitted after this period may require additional approval [E2; Source 1].
>
> **Sources**
>  
> Source 1: Refund Policy, version 2.

When the policy cannot be found, the safer response is:

> The available approved documents do not provide enough evidence to confirm the refund period. This request requires additional documentation or human review.

---

# Administration and Control

Administrators can manage:

- Approved documents.
- Document categories.
- Document versions.
- Access levels.
- Telegram users.
- API clients.
- Upload permissions.
- Reviewers.
- Reviewer domains.
- Reviewer capacity.
- Review deadlines.
- Health alerts.
- Hardening-test thresholds.

---

# Deployment Options

Boardroom AI v2 is built with n8n and PostgreSQL/PGVector. It can be deployed on a compatible cloud platform or private infrastructure.

A production setup normally includes:

- n8n.
- PostgreSQL with PGVector.
- Google Gemini models.
- Google Drive integration.
- Telegram bot integration.
- HTTPS webhooks.
- Secure secrets and credential storage.

The system can be adapted for a single organisation or offered as a managed client solution.

---

# Client Value

Boardroom AI v2 helps organisations:

- Reduce time spent searching through documents.
- Give staff faster access to approved information.
- Improve consistency of internal answers.
- Maintain visible evidence and provenance.
- Reduce confident unsupported AI responses.
- Escalate uncertainty instead of hiding it.
- Preserve human control over high-risk decisions.
- Track system quality and operational performance.
- Integrate organisational knowledge into existing applications.

---

# Important Scope Note

No AI system can guarantee zero hallucinations or zero security risk. Boardroom AI v2 is designed to reduce these risks through layered controls, testing, access restrictions, human review and auditability.

A production deployment should still include:

- Client-specific access testing.
- Data-retention rules.
- Security review.
- Human review policies.
- Backup and recovery.
- Ongoing monitoring.
- Periodic adversarial testing.
- Validation using the client’s real documents and use cases.

---

# Summary

Boardroom AI v2 is more than a document chatbot. It is a controlled organisational knowledge system that combines:

- AI-powered document search.
- Evidence-grounded answers.
- Source citations.
- Access controls.
- Human approval.
- Reviewer escalation.
- Multi-channel delivery.
- Operational analytics.
- End-to-end auditing.
- Automated anti-hallucination and security testing.

Its core design principle is simple:

> When reliable evidence exists, provide a clear, cited answer. When it does not, acknowledge the limitation and involve a human.
