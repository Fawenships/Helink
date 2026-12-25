-- HELINK community platform: additive schema only.
-- This migration is intentionally not executed by the Flutter client.
-- Admin privileges depend on a trusted JWT app_metadata.helink_role claim.

begin;

create table if not exists public.member_blocks (
  blocker_id uuid not null references auth.users(id) on delete cascade,
  blocked_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  constraint member_blocks_no_self check (blocker_id <> blocked_id)
);

create table if not exists public.connection_requests (
  id uuid primary key default gen_random_uuid(),
  requester_id uuid not null references auth.users(id) on delete cascade,
  recipient_id uuid not null references auth.users(id) on delete cascade,
  status text not null default 'pending'
    check (status in ('pending', 'accepted', 'declined', 'cancelled')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint connection_requests_no_self check (requester_id <> recipient_id)
);
create unique index if not exists connection_requests_one_pending_pair
  on public.connection_requests (
    least(requester_id, recipient_id), greatest(requester_id, recipient_id)
  ) where status = 'pending';
create index if not exists connection_requests_inbox_idx
  on public.connection_requests (recipient_id, created_at desc);
create index if not exists connection_requests_outbox_idx
  on public.connection_requests (requester_id, created_at desc);

create table if not exists public.member_connections (
  user_low uuid not null references auth.users(id) on delete cascade,
  user_high uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_low, user_high),
  constraint member_connections_sorted check (user_low < user_high)
);

create table if not exists public.community_groups (
  id uuid primary key default gen_random_uuid(),
  creator_id uuid not null references auth.users(id) on delete restrict,
  name text not null check (length(trim(name)) between 2 and 100),
  description text not null default '' check (length(description) <= 5000),
  is_private boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  archived_at timestamptz
);
create index if not exists community_groups_recent_idx
  on public.community_groups (created_at desc) where archived_at is null;

create table if not exists public.group_members (
  group_id uuid not null references public.community_groups(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'member' check (role in ('creator', 'admin', 'member')),
  joined_at timestamptz not null default now(),
  primary key (group_id, user_id)
);
create index if not exists group_members_user_idx
  on public.group_members (user_id, joined_at desc);

create table if not exists public.group_join_requests (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.community_groups(id) on delete cascade,
  requester_id uuid not null references auth.users(id) on delete cascade,
  status text not null default 'pending'
    check (status in ('pending', 'accepted', 'declined', 'cancelled')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index if not exists group_join_one_pending
  on public.group_join_requests (group_id, requester_id) where status = 'pending';

create table if not exists public.group_messages (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.community_groups(id) on delete cascade,
  sender_id uuid not null references auth.users(id) on delete restrict,
  content text not null check (length(trim(content)) between 1 and 5000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists group_messages_recent_idx
  on public.group_messages (group_id, created_at desc, id desc);

create table if not exists public.alumni_testimonials (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references auth.users(id) on delete cascade,
  title text not null check (length(trim(title)) between 2 and 160),
  academic_path text not null default '',
  professional_experience text not null default '',
  achievements text not null default '',
  challenges text not null default '',
  advice text not null default '',
  status text not null default 'published'
    check (status in ('draft', 'published', 'hidden', 'removed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists alumni_testimonials_recent_idx
  on public.alumni_testimonials (created_at desc, id desc)
  where status = 'published';

create table if not exists public.testimonial_comments (
  id uuid primary key default gen_random_uuid(),
  testimonial_id uuid not null references public.alumni_testimonials(id) on delete cascade,
  author_id uuid not null references auth.users(id) on delete cascade,
  content text not null check (length(trim(content)) between 1 and 3000),
  created_at timestamptz not null default now()
);
create index if not exists testimonial_comments_recent_idx
  on public.testimonial_comments (testimonial_id, created_at asc);

create table if not exists public.testimonial_reactions (
  testimonial_id uuid not null references public.alumni_testimonials(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  reaction text not null default 'like' check (reaction in ('like', 'support', 'inspiring')),
  created_at timestamptz not null default now(),
  primary key (testimonial_id, user_id)
);

create table if not exists public.mentor_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  domains text[] not null default '{}',
  introduction text not null default '' check (length(introduction) <= 3000),
  accepting_requests boolean not null default true,
  updated_at timestamptz not null default now()
);

create table if not exists public.mentorship_requests (
  id uuid primary key default gen_random_uuid(),
  mentor_id uuid not null references auth.users(id) on delete cascade,
  mentee_id uuid not null references auth.users(id) on delete cascade,
  domain text not null check (length(trim(domain)) between 1 and 120),
  introduction text not null default '' check (length(introduction) <= 3000),
  status text not null default 'pending'
    check (status in ('pending', 'accepted', 'declined', 'cancelled', 'completed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint mentorship_requests_no_self check (mentor_id <> mentee_id)
);
create unique index if not exists mentorship_one_active_request
  on public.mentorship_requests (mentor_id, mentee_id)
  where status in ('pending', 'accepted');

create table if not exists public.opportunities (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references auth.users(id) on delete cascade,
  title text not null check (length(trim(title)) between 2 and 200),
  description text not null check (length(trim(description)) between 1 and 10000),
  category text not null
    check (category in ('scholarship', 'internship', 'job', 'training', 'program', 'other')),
  organization text not null default '' check (length(organization) <= 200),
  deadline timestamptz,
  external_url text,
  status text not null default 'published'
    check (status in ('draft', 'published', 'hidden', 'removed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint opportunities_url_http check (
    external_url is null or external_url ~* '^https?://'
  )
);
create index if not exists opportunities_browse_idx
  on public.opportunities (category, created_at desc, id desc)
  where status = 'published';

create table if not exists public.community_events (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references auth.users(id) on delete cascade,
  kind text not null check (kind in ('announcement', 'event')),
  title text not null check (length(trim(title)) between 2 and 200),
  description text not null check (length(trim(description)) between 1 and 10000),
  organization text not null default '' check (length(organization) <= 200),
  starts_at timestamptz,
  ends_at timestamptz,
  location text not null default '' check (length(location) <= 500),
  external_url text,
  status text not null default 'published'
    check (status in ('draft', 'published', 'hidden', 'removed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint community_events_time_order check (
    starts_at is null or ends_at is null or ends_at >= starts_at
  ),
  constraint community_events_url_http check (
    external_url is null or external_url ~* '^https?://'
  )
);
create index if not exists community_events_browse_idx
  on public.community_events (starts_at asc nulls last, created_at desc)
  where status = 'published';

create table if not exists public.content_reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references auth.users(id) on delete cascade,
  target_type text not null
    check (target_type in ('profile', 'post', 'comment', 'testimonial', 'opportunity', 'event', 'group', 'group_message')),
  target_id uuid not null,
  reason text not null check (length(trim(reason)) between 2 and 100),
  details text not null default '' check (length(details) <= 3000),
  status text not null default 'open'
    check (status in ('open', 'reviewing', 'actioned', 'dismissed')),
  moderator_id uuid references auth.users(id) on delete set null,
  resolution text not null default '' check (length(resolution) <= 3000),
  created_at timestamptz not null default now(),
  resolved_at timestamptz
);
create index if not exists content_reports_queue_idx
  on public.content_reports (status, created_at asc);
create unique index if not exists content_reports_one_open_per_reporter
  on public.content_reports (reporter_id, target_type, target_id)
  where status in ('open', 'reviewing');

create table if not exists public.moderation_actions (
  id uuid primary key default gen_random_uuid(),
  moderator_id uuid not null references auth.users(id) on delete restrict,
  target_type text not null
    check (target_type in ('profile', 'post', 'comment', 'testimonial', 'opportunity', 'event', 'group', 'group_message')),
  target_id uuid not null,
  action text not null check (action in ('hide', 'restore', 'warn', 'suspend')),
  reason text not null check (length(trim(reason)) between 2 and 3000),
  created_at timestamptz not null default now()
);

create table if not exists public.platform_notifications (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references auth.users(id) on delete cascade,
  actor_id uuid references auth.users(id) on delete set null,
  kind text not null,
  entity_type text not null,
  entity_id uuid,
  created_at timestamptz not null default now(),
  read_at timestamptz
);
create index if not exists platform_notifications_inbox_idx
  on public.platform_notifications (recipient_id, created_at desc);

create table if not exists public.admin_audit_log (
  id uuid primary key default gen_random_uuid(),
  admin_id uuid not null references auth.users(id) on delete restrict,
  action text not null,
  entity_type text not null,
  entity_id uuid,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create or replace function public.helink_is_admin()
returns boolean
language sql stable
set search_path = ''
as $$
  select coalesce((auth.jwt() -> 'app_metadata' ->> 'helink_role') = 'admin', false)
$$;

create or replace function public.helink_group_role(p_group_id uuid)
returns text
language sql stable security definer
set search_path = ''
as $$
  select gm.role
  from public.group_members gm
  where gm.group_id = p_group_id and gm.user_id = auth.uid()
$$;

create or replace function public.helink_is_blocked(p_first uuid, p_second uuid)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select auth.uid() in (p_first, p_second) and exists (
    select 1 from public.member_blocks b
    where (b.blocker_id = p_first and b.blocked_id = p_second)
       or (b.blocker_id = p_second and b.blocked_id = p_first)
  )
$$;

create or replace function public.helink_content_is_hidden(p_type text, p_id uuid)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select coalesce((
    select ma.action = 'hide'
    from public.moderation_actions ma
    where ma.target_type = p_type and ma.target_id = p_id
      and ma.action in ('hide', 'restore')
    order by ma.created_at desc, ma.id desc
    limit 1
  ), false)
$$;

-- Non-members only get the name and description of private groups.
create or replace function public.helink_discoverable_private_groups()
returns table (id uuid, name text, description text, is_private boolean)
language sql stable security definer
set search_path = ''
as $$
  select g.id, g.name, g.description, g.is_private
  from public.community_groups g
  where auth.uid() is not null and g.is_private and g.archived_at is null
    and not public.helink_content_is_hidden('group', g.id)
    and not public.helink_is_blocked(g.creator_id, auth.uid())
    and not exists (select 1 from public.group_members gm
      where gm.group_id = g.id and gm.user_id = auth.uid())
  order by g.created_at desc
  limit 100
$$;

create or replace function public.helink_hidden_content_ids(p_type text)
returns setof uuid
language sql stable security definer
set search_path = ''
as $$
  select distinct ma.target_id
  from public.moderation_actions ma
  where auth.uid() is not null
    and ma.target_type = p_type
    and ma.action = 'hide'
    and not exists (
      select 1 from public.moderation_actions later
      where later.target_type = ma.target_type and later.target_id = ma.target_id
        and later.action = 'restore'
        and (later.created_at, later.id) > (ma.created_at, ma.id)
    )
$$;

create or replace function public.helink_my_blocked_member_ids()
returns setof uuid
language sql stable security definer
set search_path = ''
as $$
  select b.blocked_id from public.member_blocks b where b.blocker_id = auth.uid()
$$;

create or replace function public.helink_advance_group_join_request()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.id <> old.id or new.group_id <> old.group_id
     or new.requester_id <> old.requester_id or new.created_at <> old.created_at then
    raise exception 'Group request identity is immutable';
  end if;
  if old.status <> 'pending' or new.status not in ('accepted', 'declined') then
    raise exception 'Only pending group requests can be accepted or declined';
  end if;
  new.updated_at := now();
  return new;
end
$$;
drop trigger if exists group_join_request_transition on public.group_join_requests;
create trigger group_join_request_transition before update on public.group_join_requests
  for each row execute function public.helink_advance_group_join_request();

create or replace function public.helink_add_accepted_group_member()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  if new.status = 'accepted' and old.status = 'pending' then
    insert into public.group_members (group_id, user_id, role)
    values (new.group_id, new.requester_id, 'member')
    on conflict (group_id, user_id) do nothing;
    insert into public.platform_notifications
      (recipient_id, actor_id, kind, entity_type, entity_id)
    select new.requester_id, g.creator_id, 'group_request_accepted', 'community_group', g.id
    from public.community_groups g where g.id = new.group_id;
  end if;
  return new;
end
$$;
create or replace function public.helink_notify_group_join_request()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  insert into public.platform_notifications
    (recipient_id, actor_id, kind, entity_type, entity_id)
  select g.creator_id, new.requester_id, 'group_join_request', 'group_join_request', new.id
  from public.community_groups g where g.id = new.group_id;
  return new;
end
$$;
drop trigger if exists group_join_request_notification on public.group_join_requests;
create trigger group_join_request_notification after insert on public.group_join_requests
  for each row execute function public.helink_notify_group_join_request();

drop trigger if exists group_join_request_accept on public.group_join_requests;
create trigger group_join_request_accept after update on public.group_join_requests
  for each row execute function public.helink_add_accepted_group_member();

create or replace function public.helink_transition_mentorship_request()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.id <> old.id or new.mentor_id <> old.mentor_id or new.mentee_id <> old.mentee_id
     or new.domain <> old.domain or new.created_at <> old.created_at then
    raise exception 'Mentorship request identity is immutable';
  end if;
  if auth.uid() = old.mentee_id and old.status = 'pending' and new.status <> 'cancelled' then
    raise exception 'Mentees can only cancel pending requests';
  end if;
  if auth.uid() = old.mentor_id and old.status = 'pending'
     and new.status not in ('accepted', 'declined') then
    raise exception 'Mentors can only accept or decline pending requests';
  end if;
  if auth.uid() in (old.mentor_id, old.mentee_id) and old.status = 'accepted'
     and new.status <> 'completed' then
    raise exception 'Accepted mentorships can only be completed';
  end if;
  if auth.uid() not in (old.mentor_id, old.mentee_id) then
    raise exception 'Not a participant in this mentorship';
  end if;
  new.updated_at := now();
  return new;
end
$$;
drop trigger if exists mentorship_request_transition on public.mentorship_requests;
create trigger mentorship_request_transition before update on public.mentorship_requests
  for each row execute function public.helink_transition_mentorship_request();

create or replace function public.helink_notify_mentorship_transition()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  if new.status is distinct from old.status and new.status in ('accepted', 'declined', 'completed') then
    insert into public.platform_notifications
      (recipient_id, actor_id, kind, entity_type, entity_id)
    values (
      case when auth.uid() = new.mentor_id then new.mentee_id else new.mentor_id end,
      auth.uid(), 'mentorship_' || new.status, 'mentorship_request', new.id
    );
  end if;
  return new;
end
$$;
drop trigger if exists mentorship_request_transition_notification on public.mentorship_requests;
create trigger mentorship_request_transition_notification after update on public.mentorship_requests
  for each row execute function public.helink_notify_mentorship_transition();

create or replace function public.helink_notify_testimonial_comment()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  insert into public.platform_notifications
    (recipient_id, actor_id, kind, entity_type, entity_id)
  select t.author_id, new.author_id, 'testimonial_comment', 'testimonial', t.id
  from public.alumni_testimonials t
  where t.id = new.testimonial_id and t.author_id <> new.author_id;
  return new;
end
$$;
drop trigger if exists testimonial_comment_notification on public.testimonial_comments;
create trigger testimonial_comment_notification after insert on public.testimonial_comments
  for each row execute function public.helink_notify_testimonial_comment();

create or replace function public.helink_notify_testimonial_reaction()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  insert into public.platform_notifications
    (recipient_id, actor_id, kind, entity_type, entity_id)
  select t.author_id, new.user_id, 'testimonial_reaction', 'testimonial', t.id
  from public.alumni_testimonials t
  where t.id = new.testimonial_id and t.author_id <> new.user_id;
  return new;
end
$$;
drop trigger if exists testimonial_reaction_notification on public.testimonial_reactions;
create trigger testimonial_reaction_notification after insert on public.testimonial_reactions
  for each row execute function public.helink_notify_testimonial_reaction();

create or replace function public.helink_notify_group_message()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  insert into public.platform_notifications
    (recipient_id, actor_id, kind, entity_type, entity_id)
  select gm.user_id, new.sender_id, 'group_message', 'group_message', new.id
  from public.group_members gm
  where gm.group_id = new.group_id and gm.user_id <> new.sender_id
    and not exists (select 1 from public.member_blocks b
      where b.blocker_id = gm.user_id and b.blocked_id = new.sender_id);
  return new;
end
$$;
drop trigger if exists group_message_notification on public.group_messages;
create trigger group_message_notification after insert on public.group_messages
  for each row execute function public.helink_notify_group_message();

create or replace function public.helink_notify_publication()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
declare
  notification_kind text;
  item_type text;
begin
  if new.status <> 'published' then return new; end if;
  if tg_table_name = 'opportunities' then
    notification_kind := 'new_opportunity';
    item_type := 'opportunity';
  else
    notification_kind := 'community_' || new.kind;
    item_type := 'event';
  end if;
  insert into public.platform_notifications
    (recipient_id, actor_id, kind, entity_type, entity_id)
  select u.id, new.author_id, notification_kind, item_type, new.id
  from auth.users u
  where u.id <> new.author_id
    and not exists (select 1 from public.member_blocks b
      where b.blocker_id = u.id and b.blocked_id = new.author_id);
  return new;
end
$$;
drop trigger if exists opportunity_notification on public.opportunities;
create trigger opportunity_notification after insert on public.opportunities
  for each row execute function public.helink_notify_publication();
drop trigger if exists community_event_notification on public.community_events;
create trigger community_event_notification after insert on public.community_events
  for each row execute function public.helink_notify_publication();

create or replace function public.helink_notify_connection_transition()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  if new.status is distinct from old.status and new.status in ('accepted', 'declined') then
    insert into public.platform_notifications
      (recipient_id, actor_id, kind, entity_type, entity_id)
    values (new.requester_id, new.recipient_id,
      'connection_' || new.status, 'connection_request', new.id);
  end if;
  return new;
end
$$;
drop trigger if exists connection_transition_notification on public.connection_requests;
create trigger connection_transition_notification after update on public.connection_requests
  for each row execute function public.helink_notify_connection_transition();

create or replace function public.helink_log_moderation_action()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  insert into public.admin_audit_log (admin_id, action, entity_type, entity_id, details)
  values (new.moderator_id, new.action, new.target_type, new.target_id,
    jsonb_build_object('reason', new.reason));
  return new;
end
$$;
drop trigger if exists moderation_action_audit on public.moderation_actions;
create trigger moderation_action_audit after insert on public.moderation_actions
  for each row execute function public.helink_log_moderation_action();

create or replace function public.helink_log_report_resolution()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  if new.status is distinct from old.status then
    insert into public.admin_audit_log (admin_id, action, entity_type, entity_id, details)
    values (auth.uid(), 'report_' || new.status, 'content_report', new.id,
      jsonb_build_object('target_type', new.target_type, 'target_id', new.target_id,
        'resolution', new.resolution));
  end if;
  return new;
end
$$;
drop trigger if exists content_report_audit on public.content_reports;
create trigger content_report_audit after update on public.content_reports
  for each row execute function public.helink_log_report_resolution();

-- Preserve the existing messages/conversations RLS policies, while making
-- blocks effective for new private conversations and message sends.
create or replace function public.helink_reject_blocked_private_conversation()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  if public.helink_is_blocked(new.user1_id, new.user2_id) then
    raise exception 'A blocked member cannot start a private conversation';
  end if;
  return new;
end
$$;
drop trigger if exists conversations_block_guard on public.conversations;
create trigger conversations_block_guard before insert on public.conversations
  for each row execute function public.helink_reject_blocked_private_conversation();

create or replace function public.helink_reject_blocked_private_message()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
declare
  participant_one uuid;
  participant_two uuid;
  recipient uuid;
begin
  select c.user1_id, c.user2_id into participant_one, participant_two
  from public.conversations c where c.id = new.conversation_id;
  if participant_one is null or participant_two is null then
    return new;
  end if;
  if new.sender_id = participant_one then
    recipient := participant_two;
  elsif new.sender_id = participant_two then
    recipient := participant_one;
  else
    return new;
  end if;
  if public.helink_is_blocked(new.sender_id, recipient) then
    raise exception 'A message cannot be sent to a member involved in a block';
  end if;
  return new;
end
$$;
drop trigger if exists messages_block_guard on public.messages;
create trigger messages_block_guard before insert on public.messages
  for each row execute function public.helink_reject_blocked_private_message();

create or replace function public.helink_add_group_creator()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  insert into public.group_members (group_id, user_id, role)
  values (new.id, new.creator_id, 'creator');
  return new;
end
$$;
drop trigger if exists community_groups_add_creator on public.community_groups;
create trigger community_groups_add_creator
  after insert on public.community_groups
  for each row execute function public.helink_add_group_creator();

create or replace function public.helink_transition_connection_request()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.id <> old.id or new.requester_id <> old.requester_id
     or new.recipient_id <> old.recipient_id or new.created_at <> old.created_at then
    raise exception 'Connection request identity is immutable';
  end if;
  if old.status <> 'pending' then
    raise exception 'Only pending requests can change status';
  end if;
  if auth.uid() = old.requester_id and new.status <> 'cancelled' then
    raise exception 'Requesters can only cancel their requests';
  end if;
  if auth.uid() = old.recipient_id and new.status not in ('accepted', 'declined') then
    raise exception 'Recipients can only accept or decline requests';
  end if;
  if auth.uid() not in (old.requester_id, old.recipient_id) then
    raise exception 'Not a participant in this request';
  end if;
  new.updated_at := now();
  return new;
end
$$;
drop trigger if exists connection_request_transition on public.connection_requests;
create trigger connection_request_transition
  before update on public.connection_requests
  for each row execute function public.helink_transition_connection_request();

create or replace function public.helink_sync_accepted_connection()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  if new.status = 'accepted' and old.status = 'pending' then
    insert into public.member_connections (user_low, user_high)
    values (least(new.requester_id, new.recipient_id), greatest(new.requester_id, new.recipient_id))
    on conflict do nothing;
  end if;
  return new;
end
$$;
drop trigger if exists connection_request_sync on public.connection_requests;
create trigger connection_request_sync
  after update on public.connection_requests
  for each row execute function public.helink_sync_accepted_connection();

create or replace function public.helink_notify_request()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  insert into public.platform_notifications
    (recipient_id, actor_id, kind, entity_type, entity_id)
  values (new.recipient_id, new.requester_id, 'connection_request', 'connection_request', new.id);
  return new;
end
$$;
drop trigger if exists connection_request_notification on public.connection_requests;
create trigger connection_request_notification after insert on public.connection_requests
  for each row execute function public.helink_notify_request();

create or replace function public.helink_notify_mentorship_request()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  insert into public.platform_notifications
    (recipient_id, actor_id, kind, entity_type, entity_id)
  values (new.mentor_id, new.mentee_id, 'mentorship_request', 'mentorship_request', new.id);
  return new;
end
$$;
drop trigger if exists mentorship_request_notification on public.mentorship_requests;
create trigger mentorship_request_notification after insert on public.mentorship_requests
  for each row execute function public.helink_notify_mentorship_request();

alter table public.member_blocks enable row level security;
alter table public.connection_requests enable row level security;
alter table public.member_connections enable row level security;
alter table public.community_groups enable row level security;
alter table public.group_members enable row level security;
alter table public.group_join_requests enable row level security;
alter table public.group_messages enable row level security;
alter table public.alumni_testimonials enable row level security;
alter table public.testimonial_comments enable row level security;
alter table public.testimonial_reactions enable row level security;
alter table public.mentor_profiles enable row level security;
alter table public.mentorship_requests enable row level security;
alter table public.opportunities enable row level security;
alter table public.community_events enable row level security;
alter table public.content_reports enable row level security;
alter table public.moderation_actions enable row level security;
alter table public.platform_notifications enable row level security;
alter table public.admin_audit_log enable row level security;

create policy blocks_read_own on public.member_blocks for select to authenticated
  using (blocker_id = auth.uid());
create policy blocks_create_own on public.member_blocks for insert to authenticated
  with check (blocker_id = auth.uid() and blocked_id <> auth.uid());
create policy blocks_remove_own on public.member_blocks for delete to authenticated
  using (blocker_id = auth.uid());

create policy connection_requests_read_participant on public.connection_requests for select to authenticated
  using (requester_id = auth.uid() or recipient_id = auth.uid());
create policy connection_requests_create_self on public.connection_requests for insert to authenticated
  with check (requester_id = auth.uid() and recipient_id <> auth.uid()
    and status = 'pending' and not public.helink_is_blocked(requester_id, recipient_id));
create policy connection_requests_update_participant on public.connection_requests for update to authenticated
  using (status = 'pending' and (requester_id = auth.uid() or recipient_id = auth.uid()))
  with check (requester_id = auth.uid() or recipient_id = auth.uid());
create policy connections_read_participant on public.member_connections for select to authenticated
  using (user_low = auth.uid() or user_high = auth.uid());

create policy groups_read_public_or_member on public.community_groups for select to authenticated
  using (archived_at is null and (not is_private or creator_id = auth.uid()
    or public.helink_group_role(id) is not null or public.helink_is_admin())
    and (public.helink_is_admin() or not public.helink_content_is_hidden('group', id)));
create policy groups_create_self on public.community_groups for insert to authenticated
  with check (creator_id = auth.uid());
create policy groups_update_managers on public.community_groups for update to authenticated
  using (creator_id = auth.uid() or public.helink_group_role(id) in ('creator', 'admin') or public.helink_is_admin())
  with check (creator_id = auth.uid() or public.helink_group_role(id) in ('creator', 'admin') or public.helink_is_admin());
create policy groups_delete_creator_admin on public.community_groups for delete to authenticated
  using (creator_id = auth.uid() or public.helink_is_admin());

create policy group_members_read_visible on public.group_members for select to authenticated
  using (user_id = auth.uid() or public.helink_group_role(group_id) is not null or exists (
    select 1 from public.community_groups g where g.id = group_id and not g.is_private
  ) or public.helink_is_admin());
create policy group_members_join_public on public.group_members for insert to authenticated
  with check (user_id = auth.uid() and role = 'member' and exists (
    select 1 from public.community_groups g where g.id = group_id and not g.is_private and g.archived_at is null
  ));
create policy group_members_manage on public.group_members for update to authenticated
  using (public.helink_group_role(group_id) in ('creator', 'admin') or public.helink_is_admin())
  with check (public.helink_group_role(group_id) in ('creator', 'admin') or public.helink_is_admin());
create policy group_members_leave on public.group_members for delete to authenticated
  using ((user_id = auth.uid() and role = 'member')
    or public.helink_group_role(group_id) in ('creator', 'admin') or public.helink_is_admin());

create policy group_join_requests_participant_read on public.group_join_requests for select to authenticated
  using (requester_id = auth.uid() or public.helink_group_role(group_id) in ('creator', 'admin') or public.helink_is_admin());
create policy group_join_requests_self_create on public.group_join_requests for insert to authenticated
  with check (requester_id = auth.uid() and status = 'pending' and exists (
    select 1 from public.helink_discoverable_private_groups() g where g.id = group_id
  ));
create policy group_join_requests_managers_update on public.group_join_requests for update to authenticated
  using (status = 'pending' and (public.helink_group_role(group_id) in ('creator', 'admin') or public.helink_is_admin()))
  with check (status in ('accepted', 'declined') and (public.helink_group_role(group_id) in ('creator', 'admin') or public.helink_is_admin()));

create policy group_messages_read_members on public.group_messages for select to authenticated
  using ((public.helink_group_role(group_id) is not null or public.helink_is_admin())
    and not public.helink_is_blocked(sender_id, auth.uid())
    and (public.helink_is_admin() or not public.helink_content_is_hidden('group_message', id)));
create policy group_messages_create_members on public.group_messages for insert to authenticated
  with check (sender_id = auth.uid() and public.helink_group_role(group_id) is not null);
create policy group_messages_update_own on public.group_messages for update to authenticated
  using (sender_id = auth.uid()) with check (sender_id = auth.uid());
create policy group_messages_delete_own_or_admin on public.group_messages for delete to authenticated
  using (sender_id = auth.uid() or public.helink_group_role(group_id) in ('creator', 'admin') or public.helink_is_admin());

create policy testimonials_read_published on public.alumni_testimonials for select to authenticated
  using (((status = 'published' and not public.helink_is_blocked(author_id, auth.uid()))
    or author_id = auth.uid() or public.helink_is_admin())
    and (public.helink_is_admin() or not public.helink_content_is_hidden('testimonial', id)));
create policy testimonials_create_self on public.alumni_testimonials for insert to authenticated
  with check (author_id = auth.uid());
create policy testimonials_update_own_or_admin on public.alumni_testimonials for update to authenticated
  using (author_id = auth.uid() or public.helink_is_admin())
  with check (author_id = auth.uid() or public.helink_is_admin());
create policy testimonials_delete_own_or_admin on public.alumni_testimonials for delete to authenticated
  using (author_id = auth.uid() or public.helink_is_admin());
create policy testimonial_comments_read_visible on public.testimonial_comments for select to authenticated
  using (not public.helink_is_blocked(author_id, auth.uid()) and exists (
    select 1 from public.alumni_testimonials t where t.id = testimonial_id and t.status = 'published'
  ) and (public.helink_is_admin() or not public.helink_content_is_hidden('comment', id)));
create policy testimonial_comments_create_self on public.testimonial_comments for insert to authenticated
  with check (author_id = auth.uid() and exists (
    select 1 from public.alumni_testimonials t where t.id = testimonial_id and t.status = 'published'
  ));
create policy testimonial_comments_delete_own on public.testimonial_comments for delete to authenticated
  using (author_id = auth.uid() or public.helink_is_admin());
create policy testimonial_reactions_read_visible on public.testimonial_reactions for select to authenticated
  using (exists (select 1 from public.alumni_testimonials t where t.id = testimonial_id and t.status = 'published'));
create policy testimonial_reactions_create_self on public.testimonial_reactions for insert to authenticated
  with check (user_id = auth.uid());
create policy testimonial_reactions_delete_self on public.testimonial_reactions for delete to authenticated
  using (user_id = auth.uid());

create policy mentor_profiles_read on public.mentor_profiles for select to authenticated
  using (not public.helink_is_blocked(user_id, auth.uid()));
create policy mentor_profiles_create_self on public.mentor_profiles for insert to authenticated
  with check (user_id = auth.uid());
create policy mentor_profiles_update_self on public.mentor_profiles for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy mentor_profiles_delete_self on public.mentor_profiles for delete to authenticated
  using (user_id = auth.uid());
create policy mentorship_requests_read_participant on public.mentorship_requests for select to authenticated
  using (mentor_id = auth.uid() or mentee_id = auth.uid());
create policy mentorship_requests_create_mentee on public.mentorship_requests for insert to authenticated
  with check (mentee_id = auth.uid() and status = 'pending'
    and not public.helink_is_blocked(mentor_id, mentee_id)
    and exists (select 1 from public.mentor_profiles m where m.user_id = mentor_id and m.accepting_requests));
create policy mentorship_requests_update_participant on public.mentorship_requests for update to authenticated
  using (status in ('pending', 'accepted') and (mentor_id = auth.uid() or mentee_id = auth.uid()))
  with check (mentor_id = auth.uid() or mentee_id = auth.uid());

create policy opportunities_read_published on public.opportunities for select to authenticated
  using (((status = 'published' and not public.helink_is_blocked(author_id, auth.uid()))
    or author_id = auth.uid() or public.helink_is_admin())
    and (public.helink_is_admin() or not public.helink_content_is_hidden('opportunity', id)));
create policy opportunities_create_self on public.opportunities for insert to authenticated
  with check (author_id = auth.uid() and status in ('draft', 'published'));
create policy opportunities_update_own_or_admin on public.opportunities for update to authenticated
  using (author_id = auth.uid() or public.helink_is_admin())
  with check (author_id = auth.uid() or public.helink_is_admin());
create policy opportunities_delete_own_or_admin on public.opportunities for delete to authenticated
  using (author_id = auth.uid() or public.helink_is_admin());

create policy events_read_published on public.community_events for select to authenticated
  using (((status = 'published' and not public.helink_is_blocked(author_id, auth.uid()))
    or author_id = auth.uid() or public.helink_is_admin())
    and (public.helink_is_admin() or not public.helink_content_is_hidden('event', id)));
create policy events_create_community on public.community_events for insert to authenticated
  with check (author_id = auth.uid() and status in ('draft', 'published'));
create policy events_update_own_or_admin on public.community_events for update to authenticated
  using (author_id = auth.uid() or public.helink_is_admin())
  with check (author_id = auth.uid() or public.helink_is_admin());
create policy events_delete_own_or_admin on public.community_events for delete to authenticated
  using (author_id = auth.uid() or public.helink_is_admin());

create policy reports_read_reporter_or_admin on public.content_reports for select to authenticated
  using (reporter_id = auth.uid() or public.helink_is_admin());
create policy reports_create_self on public.content_reports for insert to authenticated
  with check (reporter_id = auth.uid() and status = 'open' and moderator_id is null);
create policy reports_admin_update on public.content_reports for update to authenticated
  using (public.helink_is_admin()) with check (public.helink_is_admin());
create policy moderation_actions_admin_read on public.moderation_actions for select to authenticated
  using (public.helink_is_admin());
create policy moderation_actions_admin_create on public.moderation_actions for insert to authenticated
  with check (moderator_id = auth.uid() and public.helink_is_admin());

create policy platform_notifications_read_own on public.platform_notifications for select to authenticated
  using (recipient_id = auth.uid());
create policy platform_notifications_mark_read on public.platform_notifications for update to authenticated
  using (recipient_id = auth.uid()) with check (recipient_id = auth.uid());
create policy admin_audit_read_admin on public.admin_audit_log for select to authenticated
  using (public.helink_is_admin());

-- SECURITY DEFINER helpers are not callable by anonymous/public roles. Policies
-- and authenticated app calls retain only the helper access they need.
revoke all on function public.helink_discoverable_private_groups() from public, anon;
grant execute on function public.helink_discoverable_private_groups() to authenticated;
revoke all on function public.helink_is_admin() from public, anon;
revoke all on function public.helink_group_role(uuid) from public, anon;
revoke all on function public.helink_is_blocked(uuid, uuid) from public, anon;
revoke all on function public.helink_content_is_hidden(text, uuid) from public, anon;
revoke all on function public.helink_hidden_content_ids(text) from public, anon;
revoke all on function public.helink_my_blocked_member_ids() from public, anon;
grant execute on function public.helink_is_admin() to authenticated;
grant execute on function public.helink_group_role(uuid) to authenticated;
grant execute on function public.helink_is_blocked(uuid, uuid) to authenticated;
grant execute on function public.helink_content_is_hidden(text, uuid) to authenticated;
grant execute on function public.helink_hidden_content_ids(text) to authenticated;
grant execute on function public.helink_my_blocked_member_ids() to authenticated;

-- Explicit grants keep the new notification stream append-only for clients;
-- notification inserts are performed only by trusted database triggers.
grant select, insert, update, delete on public.member_blocks to authenticated;
grant select, insert, update, delete on public.connection_requests to authenticated;
grant select on public.member_connections to authenticated;
grant select, insert, update, delete on public.community_groups to authenticated;
-- Membership roles are not editable through the client; this prevents an
-- ordinary group manager from promoting themselves or another member to creator.
grant select, insert, delete on public.group_members to authenticated;
grant select, insert, update on public.group_join_requests to authenticated;
grant select, insert, update, delete on public.group_messages to authenticated;
grant select, insert, update, delete on public.alumni_testimonials to authenticated;
grant select, insert, delete on public.testimonial_comments to authenticated;
grant select, insert, delete on public.testimonial_reactions to authenticated;
grant select, insert, update, delete on public.mentor_profiles to authenticated;
grant select, insert, update on public.mentorship_requests to authenticated;
grant select, insert, update, delete on public.opportunities to authenticated;
grant select, insert, update, delete on public.community_events to authenticated;
grant select, insert, update on public.content_reports to authenticated;
grant select, insert on public.moderation_actions to authenticated;
grant select on public.platform_notifications to authenticated;
grant update (read_at) on public.platform_notifications to authenticated;
grant select on public.admin_audit_log to authenticated;

-- Hidden posts and comments are also filtered by the database. A restrictive
-- policy can only narrow the existing read policies.
do $$
declare
  item record;
begin
  for item in select * from (values ('posts', 'post'), ('comments', 'comment')) as v(table_name, kind)
  loop
    if exists (
      select 1 from pg_class c join pg_attribute a on a.attrelid = c.oid
      where c.oid = to_regclass('public.' || item.table_name) and c.relrowsecurity
        and a.attname = 'id' and a.atttypid = 'uuid'::regtype
    ) then
      execute format(
        'create policy helink_hide_moderated on public.%I as restrictive for select to authenticated
           using (public.helink_is_admin() or not public.helink_content_is_hidden(%L, id))',
        item.table_name, item.kind);
    else
      raise warning 'Moderation filter not applied to public.% (check RLS and uuid id)', item.table_name;
    end if;
  end loop;
end
$$;

-- Keep Realtime limited to the existing social tables and the new tables
-- that drive live community screens. This does not change RLS policies.
do $$
declare
  relation_name text;
  relation_names text[] := array[
    'profiles', 'posts', 'messages', 'conversations',
    'connection_requests', 'community_groups', 'group_members',
    'group_messages', 'platform_notifications'
  ];
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    foreach relation_name in array relation_names loop
      if to_regclass(format('public.%I', relation_name)) is not null
        and exists (
          select 1 from pg_class c
          where c.oid = to_regclass(format('public.%I', relation_name))
            and c.relrowsecurity
        )
        and not exists (
          select 1 from pg_publication_tables
          where pubname = 'supabase_realtime'
            and schemaname = 'public' and tablename = relation_name
        ) then
        execute format('alter publication supabase_realtime add table public.%I', relation_name);
      elsif to_regclass(format('public.%I', relation_name)) is not null
        and not exists (
          select 1 from pg_class c
          where c.oid = to_regclass(format('public.%I', relation_name))
            and c.relrowsecurity
        ) then
        raise notice 'Skipped Realtime publication for public.% because RLS is not enabled', relation_name;
      end if;
    end loop;
  end if;
end
$$;

commit;
