# LIFEVERSE — Product and Architecture Blueprint

**Tagline:** Every Choice Creates a Different Life.

## Product vision
LIFEVERSE is a mobile-first interactive fiction and visual-novel platform. Players enter fictional worlds, make consequential decisions, build relationships, collect items, and unlock multiple endings. It is not a conventional reading app.

## Launch scope
- Authentication required before starting or resuming gameplay.
- Initial languages: English (`en`) and Hinglish (`hi-Latn`); schema supports additional language codes.
- All worlds and stories are free at launch. Coin purchases, paid unlocks, and ad unlocks are disabled.
- Initial sample content: MIDNIGHT ECHO, a Hinglish romantic-mystery visual novel.
- Web-first responsive application with a Capacitor-compatible path for Android packaging.

## Visual identity
- Primary background: `#0e0c12`
- Secondary background: `#100e15`
- Accent: `#ff741c`
- White and soft-grey typography.
- Cinematic artwork, immersive story presentation, restrained motion, and mobile-first layouts.

## Main player navigation
1. Home
2. Worlds
3. My Journey
4. Profile

Home discovery areas: featured world, continue journey, popular worlds, trending stories, recently added, and recommendations.

## Platform architecture
- **Frontend:** React 18, TypeScript, Vite, Tailwind CSS.
- **Backend:** Supabase PostgreSQL, Supabase Auth, Supabase Storage, RLS, and database functions / Edge Functions where trusted server-side operations are required.
- **Repository and delivery:** GitHub; deployment target to be selected during implementation.
- **Mobile:** Capacitor-compatible architecture.
- **Content:** Database-driven; story text, scenes, choices, conditions, characters, and endings must not be hardcoded in UI components.

## Reusable narrative engine
The engine loads a published story graph from the database. A story contains ordered chapters, nodes, localized node content, characters, expressions, choices, conditions, effects, and endings. A choice points to a destination node and may apply validated variable effects. The runtime evaluates conditions against a player's run state, records the choice, applies effects, and advances to the destination.

Story variables are typed and scoped to a story. They can represent affection, suspicion, courage, clues, flags, and other game state. Inventory is represented by reusable item definitions and per-run holdings. Each playthrough is a separate run, allowing replay without overwriting prior runs.

## Admin content workflow
Authorized admins create and publish worlds, stories, chapters, nodes, characters, translations, choices, effects, and endings through an admin interface. Stable UUID identifiers connect graph nodes. A publish validator must reject invalid graphs, missing required translations, invalid destinations, impossible conditions, or ending nodes without a configured ending. New stories must not require source-code changes.

## Authentication and security
- Supabase Auth manages identity and sessions.
- `profiles.id` references `auth.users.id`.
- Admin authorization is based only on the trusted JWT claim `app_metadata.role = 'admin'`; never trust user-editable `user_metadata` for authorization.
- RLS is enabled on every application table.
- Players may read published content and access only their own profile, settings, runs, history, inventory, wallet, and unlocks.
- Players cannot directly write wallet balances or coin transactions.
- Service-role credentials must never be shipped to the browser or mobile client.
- Gameplay and economy operations that need tamper resistance must be implemented as narrowly scoped server-side functions and validated against the authenticated user.

## Data and media
- PostgreSQL stores structured content and player state.
- Supabase Storage stores world posters, story covers, backgrounds, character artwork, expressions, ending art, and audio.
- Database records store storage paths / URLs and metadata, not binary media.
- Local caching may improve loading, but Supabase remains the source of truth for account progress.

## Delivery roadmap
1. Architecture, schema, migrations, Auth/RLS security design.
2. Main application UI and navigation.
3. Reusable branching story engine and cloud progress.
4. Cinematic visual-novel player and MIDNIGHT ECHO demo.
5. Admin content-management system.
6. Coin foundation, security review, performance, mobile testing, and Android readiness.

**Phase boundary:** This blueprint documents the approved architecture. It does not claim that the frontend, database migration, authentication, or admin panel has been deployed. Do not begin Phase 2 until Phase 1 is reviewed and approved.
