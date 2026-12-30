# Inbound Lead Enrichment & AI Router (n8n + Postgres + Gemini)

An agency-grade inbound lead automation pipeline built on self-hosted n8n (Docker), Neon PostgreSQL, Gemini (`gemini-3.5-flash-lite`) structured JSON outputs, and Discord webhook alerts.

> **Demo:** [Watch 75-second Loom Walkthrough](#)

## Architecture

```mermaid
flowchart LR
    A[POST /webhook/inbound-lead] -->|200 OK Immediately| B[Validate & Normalize JS]
    B --> C[Postgres: Check Duplicate]
    C --> D{Is New Lead?}
    D -- False --> E[Stop Cleanly / No Token Spend]
    D -- True --> F[Gemini API: Structured JSON]
    F --> G[Parse & Merge Enrichment]
    G --> H[Postgres: Insert Lead]
    H --> I{Priority == High?}
    I -- True --> J[Discord: #high-priority-leads]
    I -- False --> K[Logged in DB Only]

    B -. Error .-> Z[02 - Global Error Handler]
    F -. Error .-> Z
    H -. Error .-> Z
    Z --> Z1[Postgres: error_logs]
    Z1 --> Z2[Discord: Error Alert]
```

## Repository Structure

```text
.
├── workflows/
│   ├── 01-inbound-lead-enrichment-router.json
│   └── 02-global-error-handler.json
├── sql/
│   └── schema.sql
└── README.md
```

## Edge Cases & Reliability Engineering
* **Idempotency & Deduplication:** Normalizes emails (trim + lowercase) and phones before querying Postgres. Duplicate webhook retries route to the `false` branch before calling Gemini (zero wasted tokens). A `UNIQUE (email)` constraint in Postgres acts as a database-level guard against concurrent race conditions.
* **Webhook Timeout Prevention:** The Webhook node responds `200 OK` immediately so upstream senders (Meta Lead Ads, Webflow, Tally) don't time out waiting on LLM latency and trigger retry storms.
* **LLM Schema Safety:** Uses Gemini's `responseMimeType: "application/json"` and `responseSchema` enum (`High`, `Medium`, `Low`), backed by a JS validation check and a Postgres `CHECK` constraint so off-schema outputs never pollute the database.
* **Transient Failures & Rate Limits:** The Gemini HTTP Request node runs with **Retry On Fail** (3 attempts, 2000ms backoff) to absorb `429` rate limits and transient `5xx` errors. Postgres nodes also retry on transient Neon scale-to-zero cold starts.
* **Dead-Letter Error Logging:** Any unhandled production failure triggers `02 - Global Error Handler`, persisting `workflow_name`, `failed_node`, `error_message`, and the full `raw_payload` JSONB to `error_logs` plus sending a Discord alert.
* **Multi-Source Payload Support:** Handles both flat website form JSON and Meta Lead Ads `field_data` arrays in the same normalization node.
* **Data Privacy Note:** Built and tested with synthetic leads on Gemini's free tier; swap to Gemini Paid Tier 1 or OpenAI (`strict: true`) + Slack before routing real client PII.

## Quick Start
1. Run [`sql/schema.sql`](sql/schema.sql) in PostgreSQL / Neon.
2. Start n8n:
   ```bash
   docker run -d --name n8n-agency -p 5678:5678 -v n8n_data:/home/node/.n8n n8nio/n8n
   ```
3. Import both files from `workflows/`, attach your Postgres, Gemini Header Auth (`x-goog-api-key`), and Discord Webhook credentials, link `02 - Global Error Handler` in workflow settings, and publish both workflows.
