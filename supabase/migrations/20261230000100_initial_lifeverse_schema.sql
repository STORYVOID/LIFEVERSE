-- LIFEVERSE Phase 1 schema baseline
-- Review and test in a non-production Supabase project before applying.
-- This migration creates the relational content and player-state foundation.
-- It intentionally does not enable purchases or coin spending.

begin;

create extension if not exists pgcrypto;

create or replace function public.is_admin()
returns boolean
language sql
stable
set search_path = ''
as $$
  select coalesce((auth.jwt() -> 'app_metadata' ->> 'role') = 'admin', false);
$$;

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text unique,
  avatar_path text,
  preferred_language text not null default 'hi-Latn',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint profiles_language_code_chk check (preferred_language ~ '^[a-z]{2,3}(-[A-Za-z0-9]{2,8})*$')
);

create table public.user_settings (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  settings jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  constraint user_settings_object_chk check (jsonb_typeof(settings) = 'object')
);

create table public.categories (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  display_order integer not null default 0,
  created_at timestamptz not null default now()
);

create table public.worlds (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  poster_path text,
  status text not null default 'draft' check (status in ('draft','published','archived')),
  display_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.world_translations (
  id uuid primary key default gen_random_uuid(),
  world_id uuid not null references public.worlds(id) on delete cascade,
  language_code text not null,
  title text not null,
  description text not null default '',
  unique (world_id, language_code)
);

create table public.world_categories (
  world_id uuid not null references public.worlds(id) on delete cascade,
  category_id uuid not null references public.categories(id) on delete cascade,
  primary key (world_id, category_id)
);

create table public.stories (
  id uuid primary key default gen_random_uuid(),
  world_id uuid not null references public.worlds(id) on delete restrict,
  slug text not null unique,
  cover_path text,
  status text not null default 'draft' check (status in ('draft','published','archived')),
  unlock_type text not null default 'free' check (unlock_type in ('free','coins')),
  coin_price integer not null default 0 check (coin_price >= 0),
  content_version integer not null default 1 check (content_version > 0),
  start_node_id uuid,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint stories_free_price_chk check (unlock_type <> 'free' or coin_price = 0)
);

create table public.story_translations (
  id uuid primary key default gen_random_uuid(),
  story_id uuid not null references public.stories(id) on delete cascade,
  language_code text not null,
  title text not null,
  synopsis text not null default '',
  description text not null default '',
  unique (story_id, language_code)
);

create table public.chapters (
  id uuid primary key default gen_random_uuid(),
  story_id uuid not null references public.stories(id) on delete cascade,
  chapter_key text not null,
  chapter_number integer not null check (chapter_number > 0),
  status text not null default 'draft' check (status in ('draft','published','archived')),
  display_order integer not null default 0,
  created_at timestamptz not null default now(),
  unique (story_id, chapter_key),
  unique (story_id, chapter_number),
  unique (id, story_id)
);

create table public.chapter_translations (
  id uuid primary key default gen_random_uuid(),
  chapter_id uuid not null references public.chapters(id) on delete cascade,
  language_code text not null,
  title text not null,
  description text not null default '',
  unique (chapter_id, language_code)
);

create table public.characters (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  default_art_path text,
  created_at timestamptz not null default now()
);

create table public.character_translations (
  id uuid primary key default gen_random_uuid(),
  character_id uuid not null references public.characters(id) on delete cascade,
  language_code text not null,
  name text not null,
  description text not null default '',
  unique (character_id, language_code)
);

create table public.story_characters (
  story_id uuid not null references public.stories(id) on delete cascade,
  character_id uuid not null references public.characters(id) on delete restrict,
  role text,
  display_order integer not null default 0,
  primary key (story_id, character_id)
);

create table public.character_expressions (
  id uuid primary key default gen_random_uuid(),
  character_id uuid not null references public.characters(id) on delete cascade,
  expression_key text not null,
  art_path text not null,
  metadata jsonb not null default '{}'::jsonb,
  unique (character_id, expression_key),
  constraint character_expression_metadata_chk check (jsonb_typeof(metadata) = 'object')
);

create table public.story_nodes (
  id uuid primary key default gen_random_uuid(),
  story_id uuid not null references public.stories(id) on delete cascade,
  chapter_id uuid not null,
  node_key text not null,
  node_type text not null check (node_type in ('narrative','choice','ending')),
  background_path text,
  default_character_id uuid references public.characters(id) on delete set null,
  default_expression_id uuid references public.character_expressions(id) on delete set null,
  display_order integer not null default 0,
  created_at timestamptz not null default now(),
  unique (chapter_id, node_key),
  unique (id, story_id),
  foreign key (chapter_id, story_id) references public.chapters(id, story_id) on delete cascade
);

alter table public.stories
  add constraint stories_start_node_fk
  foreign key (start_node_id, id) references public.story_nodes(id, story_id)
  deferrable initially deferred;

create table public.story_endings (
  id uuid primary key default gen_random_uuid(),
  story_id uuid not null references public.stories(id) on delete cascade,
  ending_key text not null,
  art_path text,
  metadata jsonb not null default '{}'::jsonb,
  unique (story_id, ending_key),
  unique (id, story_id),
  constraint story_endings_metadata_chk check (jsonb_typeof(metadata) = 'object')
);

create table public.ending_translations (
  id uuid primary key default gen_random_uuid(),
  ending_id uuid not null references public.story_endings(id) on delete cascade,
  language_code text not null,
  title text not null,
  description text not null default '',
  unique (ending_id, language_code)
);

create table public.node_translations (
  id uuid primary key default gen_random_uuid(),
  node_id uuid not null references public.story_nodes(id) on delete cascade,
  language_code text not null,
  narrative_text text not null default '',
  dialogue jsonb not null default '[]'::jsonb,
  unique (node_id, language_code),
  constraint node_dialogue_array_chk check (jsonb_typeof(dialogue) = 'array')
);

create table public.node_endings (
  node_id uuid primary key references public.story_nodes(id) on delete cascade,
  story_id uuid not null,
  ending_id uuid not null,
  foreign key (node_id, story_id) references public.story_nodes(id, story_id) on delete cascade,
  foreign key (ending_id, story_id) references public.story_endings(id, story_id) on delete cascade
);

create table public.choices (
  id uuid primary key default gen_random_uuid(),
  story_id uuid not null,
  source_node_id uuid not null,
  destination_node_id uuid not null,
  display_order integer not null default 0,
  is_enabled boolean not null default true,
  coin_cost integer not null default 0 check (coin_cost >= 0),
  created_at timestamptz not null default now(),
  foreign key (source_node_id, story_id) references public.story_nodes(id, story_id) on delete cascade,
  foreign key (destination_node_id, story_id) references public.story_nodes(id, story_id) on delete restrict,
  unique (id, story_id)
);

create table public.choice_translations (
  id uuid primary key default gen_random_uuid(),
  choice_id uuid not null references public.choices(id) on delete cascade,
  language_code text not null,
  choice_text text not null,
  unique (choice_id, language_code)
);

create table public.story_variables (
  id uuid primary key default gen_random_uuid(),
  story_id uuid not null references public.stories(id) on delete cascade,
  variable_key text not null,
  value_type text not null check (value_type in ('integer','number','boolean','string')),
  default_value jsonb not null,
  min_number numeric,
  max_number numeric,
  unique (story_id, variable_key),
  unique (id, story_id),
  constraint story_variable_bounds_chk check (min_number is null or max_number is null or min_number <= max_number)
);

create table public.choice_conditions (
  id uuid primary key default gen_random_uuid(),
  story_id uuid not null,
  choice_id uuid not null,
  variable_id uuid not null,
  foreign key (choice_id, story_id) references public.choices(id, story_id) on delete cascade,
  foreign key (variable_id, story_id) references public.story_variables(id, story_id) on delete cascade,
  operator text not null check (operator in ('eq','neq','gt','gte','lt','lte','contains','is_set')),
  expected_value jsonb,
  constraint choice_condition_value_chk check (operator = 'is_set' or expected_value is not null)
);

create table public.choice_effects (
  id uuid primary key default gen_random_uuid(),
  story_id uuid not null,
  choice_id uuid not null,
  variable_id uuid not null,
  foreign key (choice_id, story_id) references public.choices(id, story_id) on delete cascade,
  foreign key (variable_id, story_id) references public.story_variables(id, story_id) on delete cascade,
  operation text not null check (operation in ('set','add','subtract','toggle')),
  effect_value jsonb,
  constraint choice_effect_value_chk check (operation = 'toggle' or effect_value is not null)
);

create table public.story_runs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  story_id uuid not null references public.stories(id) on delete restrict,
  current_node_id uuid,
  status text not null default 'active' check (status in ('active','completed','abandoned')),
  content_version integer not null check (content_version > 0),
  state_snapshot jsonb not null default '{}'::jsonb,
  started_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  completed_at timestamptz,
  foreign key (current_node_id, story_id) references public.story_nodes(id, story_id) on delete restrict,
  constraint story_run_snapshot_object_chk check (jsonb_typeof(state_snapshot) = 'object'),
  constraint story_run_completion_chk check ((status = 'completed' and completed_at is not null) or status <> 'completed'),
  unique (id, story_id),
  unique (id, user_id, story_id)
);

create table public.run_variables (
  run_id uuid not null,
  story_id uuid not null,
  variable_id uuid not null,
  foreign key (run_id, story_id) references public.story_runs(id, story_id) on delete cascade,
  foreign key (variable_id, story_id) references public.story_variables(id, story_id) on delete cascade,
  current_value jsonb not null,
  updated_at timestamptz not null default now(),
  primary key (run_id, variable_id)
);

create table public.choice_history (
  id uuid primary key default gen_random_uuid(),
  run_id uuid not null,
  story_id uuid not null,
  choice_id uuid not null,
  source_node_id uuid not null,
  destination_node_id uuid not null,
  foreign key (run_id, story_id) references public.story_runs(id, story_id) on delete cascade,
  foreign key (choice_id, story_id) references public.choices(id, story_id) on delete restrict,
  foreign key (source_node_id, story_id) references public.story_nodes(id, story_id) on delete restrict,
  foreign key (destination_node_id, story_id) references public.story_nodes(id, story_id) on delete restrict,
  sequence_number integer not null check (sequence_number > 0),
  selected_at timestamptz not null default now(),
  unique (run_id, sequence_number)
);

create table public.inventory_items (
  id uuid primary key default gen_random_uuid(),
  story_id uuid not null references public.stories(id) on delete cascade,
  item_key text not null,
  icon_path text,
  metadata jsonb not null default '{}'::jsonb,
  unique (story_id, item_key),
  unique (id, story_id),
  constraint inventory_item_metadata_chk check (jsonb_typeof(metadata) = 'object')
);

create table public.user_inventory (
  run_id uuid not null,
  story_id uuid not null,
  item_id uuid not null,
  foreign key (run_id, story_id) references public.story_runs(id, story_id) on delete cascade,
  foreign key (item_id, story_id) references public.inventory_items(id, story_id) on delete cascade,
  quantity integer not null default 1 check (quantity >= 0),
  acquired_at timestamptz not null default now(),
  metadata jsonb not null default '{}'::jsonb,
  primary key (run_id, item_id),
  constraint user_inventory_metadata_chk check (jsonb_typeof(metadata) = 'object')
);

create table public.unlocked_endings (
  user_id uuid not null references public.profiles(id) on delete cascade,
  story_id uuid not null references public.stories(id) on delete cascade,
  ending_id uuid not null,
  run_id uuid not null,
  foreign key (run_id, user_id, story_id) references public.story_runs(id, user_id, story_id) on delete cascade,
  unlocked_at timestamptz not null default now(),
  primary key (user_id, story_id, ending_id),
  foreign key (ending_id, story_id) references public.story_endings(id, story_id) on delete cascade
);

create table public.coin_wallets (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  balance bigint not null default 0 check (balance >= 0),
  updated_at timestamptz not null default now()
);

create table public.coin_transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  amount bigint not null check (amount <> 0),
  transaction_type text not null check (transaction_type in ('grant','spend','refund','adjustment')),
  reference_id uuid,
  idempotency_key text,
  created_at timestamptz not null default now(),
  unique (user_id, idempotency_key)
);

create table public.story_unlocks (
  user_id uuid not null references public.profiles(id) on delete cascade,
  story_id uuid not null references public.stories(id) on delete cascade,
  coins_paid bigint not null default 0 check (coins_paid >= 0),
  unlocked_at timestamptz not null default now(),
  primary key (user_id, story_id)
);

-- Create private account defaults automatically after Supabase Auth signup.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $
begin
  insert into public.profiles (id, username)
  values (new.id, nullif(new.raw_user_meta_data ->> 'username', ''))
  on conflict (id) do nothing;

  insert into public.user_settings (user_id) values (new.id)
  on conflict (user_id) do nothing;

  insert into public.coin_wallets (user_id) values (new.id)
  on conflict (user_id) do nothing;

  return new;
end;
$;

drop trigger if exists on_auth_user_created_lifeverse on auth.users;
create trigger on_auth_user_created_lifeverse
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Query and policy indexes.
create index worlds_status_order_idx on public.worlds(status, display_order);
create index stories_world_status_order_idx on public.stories(world_id, status, display_order);
create index chapters_story_order_idx on public.chapters(story_id, status, display_order);
create index story_nodes_story_chapter_order_idx on public.story_nodes(story_id, chapter_id, display_order);
create index story_nodes_chapter_fk_idx on public.story_nodes(chapter_id);
create index choices_source_order_idx on public.choices(source_node_id, is_enabled, display_order);
create index choices_destination_idx on public.choices(destination_node_id);
create index story_runs_user_status_updated_idx on public.story_runs(user_id, status, updated_at desc);
create index story_runs_story_idx on public.story_runs(story_id);
create index choice_history_run_sequence_idx on public.choice_history(run_id, sequence_number);
create index unlocked_endings_user_idx on public.unlocked_endings(user_id, story_id);
create index coin_transactions_user_created_idx on public.coin_transactions(user_id, created_at desc);
create index story_unlocks_story_idx on public.story_unlocks(story_id);

-- RLS is enabled for every application table.
do $$
declare t text;
begin
  foreach t in array array[
    'profiles','user_settings','categories','worlds','world_translations','world_categories',
    'stories','story_translations','chapters','chapter_translations','characters',
    'character_translations','story_characters','character_expressions','story_nodes',
    'story_endings','ending_translations','node_translations','node_endings','choices',
    'choice_translations','story_variables','choice_conditions','choice_effects',
    'story_runs','run_variables','choice_history','inventory_items','user_inventory',
    'unlocked_endings','coin_wallets','coin_transactions','story_unlocks'
  ] loop
    execute format('alter table public.%I enable row level security', t);
  end loop;
end $$;

-- Own profile and preferences; admins may inspect / manage as required.
create policy "profiles_select_own_or_admin" on public.profiles for select
  using (id = (select auth.uid()) or public.is_admin());
create policy "profiles_update_own_or_admin" on public.profiles for update
  using (id = (select auth.uid()) or public.is_admin())
  with check (id = (select auth.uid()) or public.is_admin());
create policy "profiles_insert_admin_only" on public.profiles for insert
  with check (public.is_admin());

create policy "settings_select_own_or_admin" on public.user_settings for select
  using (user_id = (select auth.uid()) or public.is_admin());
create policy "settings_insert_own_or_admin" on public.user_settings for insert
  with check (user_id = (select auth.uid()) or public.is_admin());
create policy "settings_update_own_or_admin" on public.user_settings for update
  using (user_id = (select auth.uid()) or public.is_admin())
  with check (user_id = (select auth.uid()) or public.is_admin());

-- Published content is readable; admins manage all content.
create policy "categories_read_all" on public.categories for select using (true);
create policy "categories_admin_all" on public.categories for all
  using (public.is_admin()) with check (public.is_admin());

create policy "worlds_read_published_or_admin" on public.worlds for select
  using (status = 'published' or public.is_admin());
create policy "worlds_admin_all" on public.worlds for all
  using (public.is_admin()) with check (public.is_admin());
create policy "world_translations_read_published_or_admin" on public.world_translations for select
  using (exists (select 1 from public.worlds w where w.id = world_id and (w.status = 'published' or public.is_admin())));
create policy "world_translations_admin_all" on public.world_translations for all
  using (public.is_admin()) with check (public.is_admin());
create policy "world_categories_read_published_or_admin" on public.world_categories for select
  using (exists (select 1 from public.worlds w where w.id = world_id and (w.status = 'published' or public.is_admin())));
create policy "world_categories_admin_all" on public.world_categories for all
  using (public.is_admin()) with check (public.is_admin());

create policy "stories_read_published_or_admin" on public.stories for select
  using (status = 'published' or public.is_admin());
create policy "stories_admin_all" on public.stories for all
  using (public.is_admin()) with check (public.is_admin());
create policy "story_translations_read_published_or_admin" on public.story_translations for select
  using (exists (select 1 from public.stories s where s.id = story_id and (s.status = 'published' or public.is_admin())));
create policy "story_translations_admin_all" on public.story_translations for all
  using (public.is_admin()) with check (public.is_admin());
create policy "chapters_read_published_or_admin" on public.chapters for select
  using (status = 'published' or public.is_admin());
create policy "chapters_admin_all" on public.chapters for all
  using (public.is_admin()) with check (public.is_admin());
create policy "chapter_translations_read_published_or_admin" on public.chapter_translations for select
  using (exists (select 1 from public.chapters c join public.stories s on s.id = c.story_id where c.id = chapter_id and s.status = 'published' and c.status = 'published') or public.is_admin());
create policy "chapter_translations_admin_all" on public.chapter_translations for all
  using (public.is_admin()) with check (public.is_admin());

create policy "characters_read_published_or_admin" on public.characters for select
  using (public.is_admin() or exists (select 1 from public.story_characters sc join public.stories s on s.id = sc.story_id where sc.character_id = id and s.status = 'published'));
create policy "characters_admin_all" on public.characters for all
  using (public.is_admin()) with check (public.is_admin());
create policy "character_translations_read_published_or_admin" on public.character_translations for select
  using (public.is_admin() or exists (select 1 from public.story_characters sc join public.stories s on s.id = sc.story_id where sc.character_id = character_id and s.status = 'published'));
create policy "character_translations_admin_all" on public.character_translations for all
  using (public.is_admin()) with check (public.is_admin());
create policy "story_characters_read_published_or_admin" on public.story_characters for select
  using (exists (select 1 from public.stories s where s.id = story_id and s.status = 'published') or public.is_admin());
create policy "story_characters_admin_all" on public.story_characters for all
  using (public.is_admin()) with check (public.is_admin());
create policy "character_expressions_read_published_or_admin" on public.character_expressions for select
  using (public.is_admin() or exists (select 1 from public.story_characters sc join public.stories s on s.id = sc.story_id where sc.character_id = character_id and s.status = 'published'));
create policy "character_expressions_admin_all" on public.character_expressions for all
  using (public.is_admin()) with check (public.is_admin());

create policy "nodes_read_published_or_admin" on public.story_nodes for select
  using (public.is_admin() or exists (select 1 from public.stories s join public.chapters c on c.story_id = s.id where s.id = story_id and s.status = 'published' and c.id = chapter_id and c.status = 'published'));
create policy "nodes_admin_all" on public.story_nodes for all
  using (public.is_admin()) with check (public.is_admin());
create policy "node_translations_read_published_or_admin" on public.node_translations for select
  using (public.is_admin() or exists (select 1 from public.story_nodes n join public.stories s on s.id = n.story_id join public.chapters c on c.id = n.chapter_id where n.id = node_id and s.status = 'published' and c.status = 'published'));
create policy "node_translations_admin_all" on public.node_translations for all
  using (public.is_admin()) with check (public.is_admin());
create policy "endings_read_published_or_admin" on public.story_endings for select
  using (public.is_admin() or exists (select 1 from public.stories s where s.id = story_id and s.status = 'published'));
create policy "endings_admin_all" on public.story_endings for all
  using (public.is_admin()) with check (public.is_admin());
create policy "ending_translations_read_published_or_admin" on public.ending_translations for select
  using (public.is_admin() or exists (select 1 from public.story_endings e join public.stories s on s.id = e.story_id where e.id = ending_id and s.status = 'published'));
create policy "ending_translations_admin_all" on public.ending_translations for all
  using (public.is_admin()) with check (public.is_admin());
create policy "node_endings_read_published_or_admin" on public.node_endings for select
  using (public.is_admin() or exists (select 1 from public.story_nodes n join public.stories s on s.id = n.story_id where n.id = node_id and s.status = 'published'));
create policy "node_endings_admin_all" on public.node_endings for all
  using (public.is_admin()) with check (public.is_admin());

create policy "choices_read_published_or_admin" on public.choices for select
  using (public.is_admin() or exists (select 1 from public.story_nodes n join public.stories s on s.id = n.story_id where n.id = source_node_id and s.status = 'published'));
create policy "choices_admin_all" on public.choices for all
  using (public.is_admin()) with check (public.is_admin());
create policy "choice_translations_read_published_or_admin" on public.choice_translations for select
  using (public.is_admin() or exists (select 1 from public.choices ch join public.story_nodes n on n.id = ch.source_node_id join public.stories s on s.id = n.story_id where ch.id = choice_id and s.status = 'published'));
create policy "choice_translations_admin_all" on public.choice_translations for all
  using (public.is_admin()) with check (public.is_admin());
create policy "variables_read_published_or_admin" on public.story_variables for select
  using (public.is_admin() or exists (select 1 from public.stories s where s.id = story_id and s.status = 'published'));
create policy "variables_admin_all" on public.story_variables for all
  using (public.is_admin()) with check (public.is_admin());
create policy "conditions_read_published_or_admin" on public.choice_conditions for select
  using (public.is_admin() or exists (select 1 from public.choices ch join public.story_nodes n on n.id = ch.source_node_id join public.stories s on s.id = n.story_id where ch.id = choice_id and s.status = 'published'));
create policy "conditions_admin_all" on public.choice_conditions for all
  using (public.is_admin()) with check (public.is_admin());
create policy "effects_read_published_or_admin" on public.choice_effects for select
  using (public.is_admin() or exists (select 1 from public.choices ch join public.story_nodes n on n.id = ch.source_node_id join public.stories s on s.id = n.story_id where ch.id = choice_id and s.status = 'published'));
create policy "effects_admin_all" on public.choice_effects for all
  using (public.is_admin()) with check (public.is_admin());

-- Story-run state is private to the owning user.
create policy "runs_select_own_or_admin" on public.story_runs for select
  using (user_id = (select auth.uid()) or public.is_admin());
create policy "runs_admin_all" on public.story_runs for all
  using (public.is_admin()) with check (public.is_admin());
create policy "run_variables_select_own_or_admin" on public.run_variables for select
  using (exists (select 1 from public.story_runs r where r.id = run_id and (r.user_id = (select auth.uid()) or public.is_admin())));
create policy "run_variables_admin_all" on public.run_variables for all
  using (public.is_admin()) with check (public.is_admin());
create policy "history_select_own_or_admin" on public.choice_history for select
  using (exists (select 1 from public.story_runs r where r.id = run_id and (r.user_id = (select auth.uid()) or public.is_admin())));
create policy "history_admin_all" on public.choice_history for all
  using (public.is_admin()) with check (public.is_admin());
create policy "inventory_select_own_or_admin" on public.user_inventory for select
  using (exists (select 1 from public.story_runs r where r.id = run_id and (r.user_id = (select auth.uid()) or public.is_admin())));
create policy "inventory_admin_write" on public.user_inventory for all
  using (public.is_admin()) with check (public.is_admin());
create policy "inventory_items_read_published_or_admin" on public.inventory_items for select
  using (public.is_admin() or exists (select 1 from public.stories s where s.id = story_id and s.status = 'published'));
create policy "inventory_items_admin_all" on public.inventory_items for all
  using (public.is_admin()) with check (public.is_admin());

create policy "unlocked_endings_select_own_or_admin" on public.unlocked_endings for select
  using (user_id = (select auth.uid()) or public.is_admin());
create policy "unlocked_endings_admin_write" on public.unlocked_endings for all
  using (public.is_admin()) with check (public.is_admin());

-- Wallet / ledger are read-only to players. No client write policies are created.
create policy "wallet_select_own_or_admin" on public.coin_wallets for select
  using (user_id = (select auth.uid()) or public.is_admin());
create policy "transactions_select_own_or_admin" on public.coin_transactions for select
  using (user_id = (select auth.uid()) or public.is_admin());
create policy "unlocks_select_own_or_admin" on public.story_unlocks for select
  using (user_id = (select auth.uid()) or public.is_admin());
create policy "unlocks_admin_all" on public.story_unlocks for all
  using (public.is_admin()) with check (public.is_admin());

commit;
