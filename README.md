# LIFEVERSE
**Every Choice Creates a Different Life.**

LIFEVERSE is a mobile-first interactive fiction and visual-novel platform.

## Run locally
- Install Node.js 20 or newer.
- Run `npm install`.
- Run `npm run dev` and open the local Vite URL.
- Run `npm run build` to type-check and create a production build.

## Current implementation
Phase 2 UI foundation: responsive cinematic shell, Home / Worlds / My Journey / Profile navigation, story cards, story detail previews, and local search.

The current story catalogue and profile are static preview data. Authentication, Supabase persistence, the narrative runtime, actual choices, and admin CMS are not connected yet. Those remain later roadmap phases; this UI does not pretend to save gameplay progress.

See `docs/BLUEPRINT.md`, `docs/DATABASE_ARCHITECTURE.md`, and `docs/GAME_ENGINE.md` for the approved product and technical contracts.
