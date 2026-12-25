# LIFEVERSE — Project Blueprint

Tagline: Every Choice Creates a Different Life.

## Product
A global, mobile-first interactive story platform.

## Launch Languages
- English
- Hinglish

Architecture must support adding more languages later.

## Visual Design
- Cinematic dark interface
- Premium artwork
- Purple and orange accents
- Mobile-first responsive layout

## Player Account
- Registration and login required
- Email and password authentication
- Forgot password
- Cloud-based journey progress

## Main Navigation
1. Home
2. Explore
3. My Journey
4. Achievements
5. Profile

## Initial Worlds
1. Survival
2. Love Story
3. Reincarnation

## Story Format
- Text
- Images
- Character dialogues
- Interactive choices
- Branching scenes
- Story variables and consequences
- Multiple endings
- Save and resume

## Coin System
- Wallet architecture included from the beginning.
- All launch stories remain free.
- No coin purchases at launch.
- Future stories can require coins.
- Admin controls free/paid status and coin price.
- Paid unlocks will be activated in a future update.

## Admin Panel
- Manage worlds and stories
- Manage chapters and scenes
- Manage characters
- Upload artwork
- Create choices and consequences
- Configure endings
- Manage English and Hinglish content
- Configure free/coin unlock settings
- Publish and unpublish content

## Technical Plan
- React
- Vite
- TypeScript
- Supabase
- Vercel
- GitHub
- Capacitor for future Android packaging

## Architecture Rules
- Keep story content separate from application code.
- Use stable IDs for all story elements.
- Store translations separately from UI components.
- Support branching choices without hardcoding individual stories.
- Admin must be able to add new worlds without code changes.
- Preserve existing working features when updating files.
- Validate changes before moving to the next development stage.

## Development Stages
1. Architecture and database
2. UI foundation
3. Authentication and languages
4. Story engine
5. Player progress
6. Admin panel
7. Initial stories
8. Testing and deployment
