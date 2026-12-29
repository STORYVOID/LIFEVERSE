# LIFEVERSE — Reusable Narrative Engine Contract

## Purpose
One runtime must play stories of different genres and presentation styles. Story content is data, not React component code.

## Runtime input
The engine receives:
- Story and published content version.
- Ordered chapters and a start node.
- Node content in the selected language with fallback language policy.
- Character and expression assets.
- Choices, conditions, effects, and destination nodes.
- Ending definitions.
- The current authenticated user's run state.

## Node contract
A node has a stable UUID, chapter, stable key, and type:
- `narrative`: dialogue / narration and optional automatic continuation.
- `choice`: content plus one or more eligible choices.
- `ending`: terminal content and a reference to a story ending.

Node translation holds narrative text and a structured dialogue list. A dialogue entry can identify a character, speaker label, text, expression key, and optional emotion / animation metadata. Missing optional art must degrade gracefully.

## Choice contract
Each choice:
1. Belongs to one source node.
2. Points to a destination node in the same story.
3. Has localized text.
4. May have conditions evaluated against run variables / flags / inventory.
5. May apply validated effects after selection.
6. May be free or carry a future coin requirement.

The engine must re-check conditions and any coin requirement on the trusted server before committing consequential state. UI visibility is not authorization.

## Variable and effect model
Variable definitions specify key, type, default, and optional bounds. Supported initial types: integer, number, boolean, and string. Effects are validated against variable type. Numeric affection / bond values may be clamped to a configured range such as 0–100. Flag operations must be explicit rather than inferred from arbitrary client payloads.

## Run lifecycle
- Start: create a new run with initial variable defaults and the story start node.
- Resume: load the user's active run and current state from Supabase.
- Select: validate choice, record history, apply effects, and advance node as one logical server-validated operation.
- Save: persist current node and variable state; cloud state is authoritative.
- Complete: record ending and unlock gallery entry idempotently.
- Replay: create a new run; keep prior run history and unlocked endings.

## Rewind
Rewind is based on recorded choice history / checkpoints. The implementation must define whether rewind reverses effects or restores a prior snapshot. It must not delete coin ledger history or bypass server-side checks.

## Visual-novel presentation
A reusable presentation layer renders background, character sprite / expression, dialogue, typewriter text, tap-to-complete typing, choices, bond meter, coins, audio controls, transitions, and rewind. The presentation layer must not contain story-specific Rhea logic.

## Admin publish validation
Before publishing:
- Story has a start node in its first playable chapter.
- Every choice destination exists and belongs to the same story.
- Required translated content exists for configured launch languages or a defined fallback is configured.
- Ending nodes reference a valid ending belonging to the story.
- Choice conditions and effects reference variables from the same story.
- Variable types and effect operations are compatible.
- No required character / expression / asset reference is broken.
- Coin price is zero for free stories; paid features remain disabled at launch.

## Content versioning
Published story edits increment a content version. A run stores the version it started with. Runtime policy for an active run on a newer story version must be explicit (continue pinned compatible content, migrate safely, or ask the player to restart); never silently reinterpret old choice history.
