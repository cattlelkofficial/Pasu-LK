-- Publish live cattle listing and favourite changes to Realtime subscribers so
-- web and mobile clients remove deleted or hidden listings immediately.
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'cow_listings'
  ) then
    alter publication supabase_realtime add table public.cow_listings;
  end if;

  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'favourites'
  ) then
    alter publication supabase_realtime add table public.favourites;
  end if;
end $$;
