# Story: <Story Title>

## Goal
<!-- Describe the story outcome in 1-2 sentences. This prevents the builder
     from solving the wrong problem. Write it so the builder can check:
     "Am I still working toward this?"
     Example: Implement the database foundation for account-level billing. -->


## Architecture References
<!-- List specific documents and specific sections the implementation must
     follow. This prevents builders from making reasonable-but-wrong
     architectural choices by pointing them to the system design.
     Example:
     billing-system.md (in vault project workspace):
     - Account-Level Plans
     - Data Model
     - Plan Definitions -->


## Scope
<!-- What is included in this story. Be concrete: name the tables, models,
     endpoints. The most common loop failure is scope creep — explicit scope
     tells the builder exactly what to build, nothing more.
     Example:
     Create the following tables and models:
     - plan_definitions
     - features
     - plan_definition_features (join)
     Add required model associations. -->


## Out of Scope
<!-- What must NOT be changed. Name the things the builder will be tempted
     to touch but shouldn't. Builders encounter adjacent code and "helpfully"
     fix or extend it — this section prevents that.
     Example:
     - Stripe checkout flows
     - UI changes
     - Agency cap logic -->


## Implementation Plan
<!-- Ordered steps to implement the story. Each step should be a concrete
     action with something testable. Builders use TDD — write a failing test,
     then implement until it passes. Ordered steps prevent wandering — the
     builder works through them sequentially instead of deciding its own approach.
     Example:
     1. Create plan_definitions migration and model
        Test: model loads, required fields validated
     2. Create features migration and model
        Test: model loads, name uniqueness enforced
     3. Create plan_definition_features join table
        Test: join works, no orphans allowed
     4. Add model associations
        Test: plan_definition.features returns expected collection -->


## Constraints
<!-- Rules the implementation must follow. Name specific patterns, frameworks,
     and things the builder must not introduce. These are guardrails that prevent
     locally-reasonable decisions that violate project conventions.
     Example:
     - Rails migrations only
     - Follow naming conventions in architecture doc
     - Do not introduce tables beyond those defined -->


## Validation
<!-- Commands or tests that confirm the story works. Give the builder concrete
     commands to run and concrete things to check. Without validation, the loop
     can't tell if it's making progress — it runs code, gets no feedback, and drifts.
     Example:
     Run:
       rails db:migrate
       bundle exec rspec
     Confirm:
     - Migrations succeed
     - schema.rb updated correctly
     - Models load successfully -->


## Stop Condition
<!-- When the loop should consider the story complete. Write as a checklist the
     builder can evaluate after each cycle: "Am I done?" Without this, builders
     keep "improving" code that already works.
     Example:
     Stop when:
     - All migrations exist and succeed
     - Schema matches the architecture
     - Tests pass
     - Models load without errors -->


## Expected Deliverables
<!-- Artifacts that should exist when finished. This lets the builder (and you)
     verify completeness by checking for concrete files and outputs, not just
     "it works."
     Example:
     - Migration files for all new tables
     - Model files for each table
     - Associations defined
     - Passing tests -->


## If Stuck
<!-- Instructions for how the loop should recover. Cover at least two failure
     modes you can anticipate. This prevents the loop from spinning on the same
     error — instead of retrying, the builder follows a recovery path.
     Example:
     If migrations fail repeatedly:
     1. Inspect schema.rb for conflicts
     2. Correct migration
     3. Retry
     If tests fail due to missing models:
     1. Create required models
     2. Add minimal associations
     3. Rerun tests -->


## Files Likely Involved
<!-- File paths or patterns the implementation will touch. This dramatically
     reduces loop wandering — the builder knows where to look instead of
     scanning the whole repo.
     Example:
     db/migrate/*
     app/models/plan_definition.rb
     app/models/feature.rb
     spec/models/* -->
