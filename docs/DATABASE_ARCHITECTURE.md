
# LIFEVERSE Database Architecture

## 1. Technology
- Supabase PostgreSQL
- Supabase Auth
- Supabase Storage
- Row Level Security (RLS)

## 2. User System
### profiles
- id (references auth.users)
- username
- avatar_url
- preferred_language
- created_at
- updated_at

### user_roles
- id
- user_id
- role (admin/player)

### user_settings
- user_id
- settings (JSONB)

## 3. World System
### worlds
- id
- slug
- cover_image
- status
- display_order
- created_at

### world_translations
- id
- world_id
- language_code (en/hi-Latn)
- title
- description

## 4. Story System
### stories
- id
- world_id
- slug
- cover_image
- unlock_type (free/coins)
- coin_price
- status
- display_order

### story_translations
- id
- story_id
- language_code
- title
- description

### chapters
- id
- story_id
- chapter_number
- status
- display_order

### chapter_translations
- id
- chapter_id
- language_code
- title
- description

## 5. Characters
### characters
- id
- story_id
- avatar_url

### character_translations
- id
- character_id
- language_code
- name
- description

## 6. Scene Engine
### scenes
- id
- chapter_id
- scene_key
- scene_type (narrative/choice/ending)
- background_url
- character_id
- ending_id
- display_order

### scene_translations
- id
- scene_id
- language_code
- content
- dialogue
- speaker_text

## 7. Choices
### choices
- id
- scene_id
- next_scene_id
- display_order
- is_enabled

### choice_translations
- id
- choice_id
- language_code
- choice_text

## 8. Story Variables
### story_variables
- id
- story_id
- variable_key
- default_value

### choice_effects
- id
- choice_id
- variable_id
- operation
- effect_value

Supported operations:
- set
- add
- subtract

## 9. Endings
### endings
- id
- story_id
- ending_key
- ending_image

### ending_translations
- id
- ending_id
- language_code
- title
- description

## 10. Player Progress
### story_runs
- id
- user_id
- story_id
- current_scene_id
- status
- started_at
- updated_at
- completed_at

### run_variables
- id
- run_id
- variable_id
- current_value

### choice_history
- id
- run_id
- choice_id
- selected_at

## 11. Coin Economy
### wallets
- user_id
- balance

### coin_transactions
- id
- user_id
- amount
- transaction_type
- reference_id
- created_at

### story_unlocks
- id
- user_id
- story_id
- coins_paid
- unlocked_at

All launch stories are free.
Coin purchases and paid unlocks remain disabled
until a future update.

## 12. Security
- Enable RLS on all user-related tables.
- Users can only access their own profiles and progress.
- Admin permissions must be verified securely.
- Never allow users to directly edit their coin balance.
- Coin spending must use an atomic database function.
- Never expose Supabase service-role keys in frontend code.

## 13. Architecture Rules
- All content must be managed through database records.
- UI must not contain hardcoded story content.
- Every scene must have a stable ID.
- Choices must connect to valid next scenes.
- Every localized content record must have a language code.
- English and Hinglish are launch languages.
- More languages must be supported without restructuring.
- Progress saving must preserve scene and variable state.
- Content additions must not require application code changes.

## 14. Future Admin Features
- Create and edit worlds.
- Create stories and chapters.
- Create scenes and branching choices.
- Manage characters and endings.
- Upload images.
- Manage translations.
- Set free or coin unlock status.
- Publish and unpublish content.
