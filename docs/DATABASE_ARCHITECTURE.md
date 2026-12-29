# LIFEVERSE — Database Architecture (Phase 1)

**Status:** Approved design baseline; SQL migration is version-controlled but has not been applied to a Supabase project.

## 1. Design principles
- PostgreSQL is the source of truth for published content and account progress.
- UUID primary keys provide stable references for graph nodes and content records.
- Narrative content is separated from presentation code and localized in translation tables.
- Content is authored as a directed graph: a choice references a destination node.
- A `story_run` is one playthrough. Replay creates a new run rather than resetting history.
- JSONB is reserved for flexible snapshots / structured dialogue payloads; relationships and frequently queried entities remain relational.
- Timestamps are stored as `timestamptz`; server-generated timestamps are authoritative.
- Every content table has explicit publication state where appropriate.
- Foreign keys, uniqueness constraints, check constraints, and indexes enforce structural integrity.

## 2. Identity and authorization

### `profiles`
One row per Supabase Auth user. `id` is both primary key and FK to `auth.users(id)`. Holds public profile fields such as username, avatar path, preferred language, and timestamps.

### `user_settings`
One row per user for non-security preferences such as sound, reduced motion, and display settings.

**Admin source of truth:** JWT `app_metadata.role = 'admin'`. Do not create a client-writable role table as an authorization source. Only trusted server-side tooling may set app metadata. RLS helper `public.is_admin()` reads the signed JWT app metadata claim.

## 3. Content model

### Worlds and categories
- `categories`: reusable genre/category records with stable slug and display order.
- `worlds`: world identity, slug, poster path, visibility status, and display order.
- `world_translations`: localized world title and description.
- `world_categories`: many-to-many mapping between worlds and categories.

### Stories and chapters
- `stories`: belongs to a world; includes slug, cover path, status, unlock type, coin price, and content version.
- `story_translations`: localized title, synopsis, and optional long description.
- `chapters`: ordered chapter records within a story, with a stable chapter key and status.
- `chapter_translations`: localized chapter title and description.

All launch stories use `unlock_type = 'free'` and `coin_price = 0`. The database may describe future coin-locked content, but purchase / unlock spending is not enabled at launch.

### Characters and visual assets
- `characters`: reusable character identity, not restricted to one story.
- `story_characters`: many-to-many relationship between stories and characters, with optional role / sort order.
- `character_translations`: localized name and description.
- `character_expressions`: expression key, artwork path, and optional metadata (neutral, happy, shy, surprised, etc.).

### Narrative graph
- `story_nodes`: scene/node identity, chapter, stable node key, node type, background path, optional default character / expression, and display order.
- `node_translations`: localized narrative text and structured dialogue payload. Dialogue payload is JSONB with a documented application-level schema (speaker character ID or label, text, expression, optional presentation metadata).
- `choices`: choice identity, source node, destination node, sort order, enabled state, and optional coin requirement.
- `choice_translations`: localized choice label.
- `choice_conditions`: conditions that must pass for a choice to be visible / selectable.
- `story_variables`: typed variable definitions and defaults, scoped to a story.
- `choice_effects`: variable mutations caused by a choice (set, add, subtract, or boolean flag operations as defined by the engine).

Node types include narrative, choice, and ending. The runtime must not assume every node has a choice; a node may auto-advance or present dialogue according to its content.

### Endings
- `story_endings`: stable ending key, story association, optional artwork path, and ending metadata.
- `ending_translations`: localized ending title and description.
- An ending node references its configured ending. Unlocking an ending is recorded per player run and user.

## 4. Player state

### `story_runs`
One row per playthrough: user, story, current node, run status, content version snapshot, start / update / completion timestamps. A user may have multiple runs for the same story.

### `run_variables`
Current values for story variables in a run. Unique per run and variable. Values use JSONB to support typed scalar values while the variable definition controls validation.

### `choice_history`
Append-only record of choices selected in a run, including source node, destination node, choice, sequence number, and timestamp. Sequence uniqueness preserves deterministic rewind / replay ordering.

### `inventory_items` and `user_inventory`
Reusable story-scoped item definitions and per-run quantities / acquisition metadata. Inventory is run-scoped so replay does not leak items across playthroughs.

### `unlocked_endings`
Records endings achieved by a user for a story, with the run that unlocked them and timestamp. Unique user/story/ending prevents duplicate gallery entries.

Progress save must update current node and run variables consistently. Player clients have read-only RLS access to run state, run variables, choice history, inventory, and ending unlock records; trusted Edge Functions / narrowly scoped database functions will perform validated writes. This prevents clients from inventing choices, jumping to arbitrary nodes, or granting themselves items / endings. Client-side cache is optional and never authoritative. Rewind must use recorded history / checkpoints and must not fabricate a choice or silently alter wallet transactions.

## 5. Coin foundation

- `coin_wallets`: one wallet per user, non-negative integer balance.
- `coin_transactions`: immutable ledger entries with signed amount, transaction type, reference, and timestamp.
- `story_unlocks`: unique user/story unlock record and price paid.
- Players may read their own wallet, ledger, and unlocks.
- Players cannot insert, update, or delete wallet or ledger records directly.
- Future spend / grant operations must use an atomic, server-validated database function or Edge Function with idempotency protection and transaction locking.
- Launch configuration: all stories free; no real-money purchase, paid unlock, ad reward, or spending operation enabled.

## 6. Relationship map

```text
auth.users
  └── profiles ── user_settings
       ├── story_runs ── run_variables
       │      ├── choice_history
       │      └── user_inventory ── inventory_items
       ├── unlocked_endings ── story_endings
       ├── coin_wallets
       └── coin_transactions

worlds ── world_translations
  ├── world_categories ── categories
  └── stories ── story_translations
       ├── chapters ── chapter_translations
       │    └── story_nodes ── node_translations
       │         └── choices ── choice_translations
       │              ├── choice_conditions
       │              └── choice_effects ── story_variables
       ├── story_characters ── characters ── character_expressions
       └── story_endings ── ending_translations
```

## 7. RLS policy model

RLS is enabled on all public application tables.

| Data | Anonymous / player | Admin |
|---|---|---|
| Published worlds, categories, stories, chapters, nodes, translations, characters, choices, endings | Read published content only | Full content management |
| Draft / archived content | No access | Full content management |
| Profiles and settings | Own rows only | Admin support access as explicitly needed |
| Runs, variables, history, inventory | Own rows only | No routine player-state mutation |
| Wallet, transactions, unlocks | Own rows read-only | Server-side support only |
| Storage media | Read public published assets; upload/manage restricted to admin | Manage content assets |

Policies must check ownership through `auth.uid()` and admin status through `public.is_admin()`. The initial migration intentionally grants players no direct INSERT / UPDATE / DELETE policy on gameplay state or wallet tables. Trusted server-side operations are required for gameplay mutations; service-role credentials remain server-only. Never rely on hidden UI controls as security. Storage bucket policies must mirror content visibility and admin upload permissions.

## 8. Indexing and constraints
- Unique indexes on slugs, language codes per translated entity, chapter number / order, node key per chapter, variable key per story, expression key per character, ending key per story, and sequence number per run.
- Index all foreign-key columns used in joins and RLS ownership filters.
- Check constraints enforce valid statuses, node types, unlock types, non-negative prices / balances / quantities, supported effect operations, and supported variable types.
- Choice destinations must belong to the same story as the source node. Cross-story edges are invalid.
- Publish validation checks that each story has a valid start node, all destinations exist, ending nodes map to endings belonging to the same story, required translations exist, and no invalid / dangling graph references remain.

## 9. Migration and deployment rules
1. Keep schema changes in ordered files under `supabase/migrations/`.
2. Review migration SQL before applying it to the Supabase project.
3. Never place project secrets or service-role keys in GitHub.
4. Apply migrations first to a non-production Supabase project and verify RLS with anonymous, player, and admin test accounts.
5. Back up production data before future destructive migrations.
6. Do not edit an already-applied migration; add a new forward migration.

## 10. Explicit non-goals for Phase 1
This phase defines architecture and the database baseline only. It does not build the player UI, admin UI, story runtime, authentication screens, visual-novel mode, or apply the SQL to a live Supabase project.
