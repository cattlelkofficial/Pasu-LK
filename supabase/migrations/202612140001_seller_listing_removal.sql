-- Enable listing owners to hide (set inactive) or permanently delete their own
-- cattle listings while preserving financial transactions and moderation reports.

alter table public.enquiries
  drop constraint if exists enquiries_cow_listing_id_fkey;

alter table public.enquiries
  add constraint enquiries_cow_listing_id_fkey
  foreign key (cow_listing_id)
  references public.cow_listings(id)
  on delete cascade;

drop policy if exists "owners update listings" on public.cow_listings;
create policy "owners update listings" on public.cow_listings
  for update to authenticated
  using (
    public.current_role() = 'admin'::public.user_role
    or (
      seller_id = (select auth.uid())
      and listing_status = any (
        array[
          'draft'::public.listing_status,
          'pending'::public.listing_status,
          'rejected'::public.listing_status,
          'approved'::public.listing_status,
          'inactive'::public.listing_status
        ]
      )
    )
  )
  with check (
    public.current_role() = 'admin'::public.user_role
    or (
      seller_id = (select auth.uid())
      and listing_status <> 'approved'::public.listing_status
    )
  );

drop policy if exists "owners delete own listings" on public.cow_listings;
create policy "owners delete own listings" on public.cow_listings
  for delete to authenticated
  using (
    seller_id = (select auth.uid())
    and not exists (
      select 1 from public.transactions t
      where t.listing_id = cow_listings.id
    )
    and not exists (
      select 1 from public.user_reports r
      where r.reported_listing_id = cow_listings.id
    )
    and not exists (
      select 1 from public.user_reports r
      join public.conversations c on c.id = r.reported_conversation_id
      where c.listing_id = cow_listings.id
    )
  );
