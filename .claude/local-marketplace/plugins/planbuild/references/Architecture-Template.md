# <System Name>

## Overview
<!-- What this system does and why it exists. 1-3 paragraphs. Write for
     someone who understands the codebase but hasn't seen this design yet.
     Include the business problem it solves and the high-level approach. -->


## Goals
<!-- What this system must achieve. Bulleted list of concrete outcomes.
     These help the planner understand what "done" looks like at the system
     level and help you evaluate whether the design actually solves the problem. -->


## Non-Goals
<!-- What this system explicitly does NOT do. Prevents scope creep at the
     design level — the planner uses this to avoid generating stories for
     work that belongs to a different system. -->


## Data Model
<!-- Tables, models, and their relationships. Be specific about column names,
     types, and associations. The planner uses this to generate schema stories.
     Use whatever format is clear — ERD-style text, table definitions, or prose. -->


## Services
<!-- Business logic components, service objects, or modules. Describe what each
     service does, its inputs/outputs, and which models it operates on. The
     planner uses this to generate implementation stories separate from schema. -->


## APIs / Endpoints
<!-- External-facing or internal API endpoints this system exposes. Include
     method, path, request/response shape, and authorization requirements.
     The planner generates API stories from this section. -->


## Integrations
<!-- External systems this design depends on or connects to. Include what data
     flows in/out and any constraints (rate limits, webhooks, sandbox vs prod). -->


## Jobs / Workers
<!-- Background jobs, scheduled tasks, or async workers. Include trigger
     conditions, frequency, and what they operate on. -->


## UI Components
<!-- Frontend components, pages, or views this system requires. Include what
     data they display and what actions they support. Skip this section if
     the system is backend-only. -->


## Migrations / Data Changes
<!-- Database migrations, data backfills, or schema changes needed to support
     this design. Order matters — list them in the sequence they must run.
     The planner uses this to identify sequential dependencies between stories. -->


## Constraints
<!-- Technical constraints, conventions, or rules that apply across the entire
     system. These flow into the Constraints section of every story the planner
     generates from this architecture doc. -->


## Open Questions
<!-- Decisions not yet made. The planner will skip these areas — they need
     to be resolved before stories can be generated for them. Remove items
     as you resolve them and update the relevant sections above. -->
