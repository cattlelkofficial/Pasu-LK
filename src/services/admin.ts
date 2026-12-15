import { supabase } from '../lib/supabase'

export type AdminListing = {
  id: string
  title: string
  breed: string
  gender?: string
  estimated_age_months?: number | null
  asking_price_lkr: number
  daily_yield_liters: number
  district: string
  city: string
  description?: string
  health_condition?: string
  vaccination_status?: string
  pregnancy_status?: string | null
  listing_status: string
  verification_status: string
  rejection_reason: string | null
  created_at: string
  updated_at?: string
  profiles: {
    full_name: string
    email: string
    is_verified: boolean
    is_suspended: boolean
  } | null
  cow_images?: { image_url: string; is_primary: boolean; display_order: number }[]
}

export type AdminReport = {
  id: string
  reported_user_id: string | null
  reported_listing_id: string | null
  reported_conversation_id: string | null
  category: string
  description: string
  status: 'open' | 'investigating' | 'resolved' | 'dismissed'
  resolution_notes: string | null
  created_at: string
  updated_at: string
  reporter?: { full_name: string; email: string } | null
  reported_user?: { full_name: string; email: string } | null
  reported_listing?: { title: string } | null
}

export type CommissionBracket = {
  id: string
  minimum_price_lkr: number
  maximum_price_lkr: number | null
  commission_percentage: number
  condition_adjustment: number
  is_active: boolean
}

export type PlatformSettingRow = {
  key: string
  value: unknown
  description: string | null
  updated_at: string
}

export type AuditLogRow = {
  id: string
  action_type: string
  target_entity: string
  target_id: string | null
  reason: string | null
  created_at: string
  admin?: { full_name: string; email: string } | null
}

async function assertAdmin() {
  if (!supabase) throw new Error('Administrator access is unavailable in preview mode.')
  const { data: user, error: userError } = await supabase.auth.getUser()
  if (userError || !user.user) throw userError || new Error('Your session has expired.')
  const { data: profile, error } = await supabase
    .from('profiles')
    .select('role,is_suspended')
    .eq('id', user.user.id)
    .single()
  if (error) throw error
  if (profile.role !== 'admin' || profile.is_suspended) {
    throw new Error('Administrator access required.')
  }
  return user.user.id
}

export async function getAdminOverview() {
  await assertAdmin()
  const [
    users,
    listings,
    active,
    pending,
    rejected,
    sold,
    transactions,
    completed,
    revenue,
    reports,
    verifications,
  ] = await Promise.all([
    supabase!.from('profiles').select('id', { count: 'exact', head: true }),
    supabase!.from('cow_listings').select('id', { count: 'exact', head: true }),
    supabase!
      .from('cow_listings')
      .select('id', { count: 'exact', head: true })
      .eq('listing_status', 'approved'),
    supabase!
      .from('cow_listings')
      .select('id', { count: 'exact', head: true })
      .eq('listing_status', 'pending'),
    supabase!
      .from('cow_listings')
      .select('id', { count: 'exact', head: true })
      .eq('listing_status', 'rejected'),
    supabase!
      .from('cow_listings')
      .select('id', { count: 'exact', head: true })
      .eq('listing_status', 'sold'),
    supabase!.from('transactions').select('id', { count: 'exact', head: true }),
    supabase!
      .from('transactions')
      .select('id,commission_amount_lkr', { count: 'exact' })
      .eq('transaction_status', 'completed'),
    supabase!
      .from('transactions')
      .select('commission_amount_lkr')
      .eq('transaction_status', 'completed'),
    supabase!
      .from('user_reports')
      .select('id', { count: 'exact', head: true })
      .in('status', ['open', 'investigating']),
    supabase!
      .from('seller_verification_requests')
      .select('id', { count: 'exact', head: true })
      .eq('status', 'pending'),
  ])
  for (const result of [
    users,
    listings,
    active,
    pending,
    rejected,
    sold,
    transactions,
    completed,
    revenue,
    reports,
    verifications,
  ]) {
    if (result.error) throw result.error
  }
  return {
    users: users.count || 0,
    listings: listings.count || 0,
    active: active.count || 0,
    pending: pending.count || 0,
    rejected: rejected.count || 0,
    sold: sold.count || 0,
    transactions: transactions.count || 0,
    completed: completed.count || 0,
    revenue: (revenue.data || []).reduce(
      (sum, row) => sum + Number(row.commission_amount_lkr || 0),
      0,
    ),
    reports: reports.count || 0,
    pendingVerifications: verifications.count || 0,
  }
}

export async function getAdminListings(status = 'pending') {
  await assertAdmin()
  let query = supabase!
    .from('cow_listings')
    .select(
      'id,title,breed,gender,estimated_age_months,asking_price_lkr,daily_yield_liters,district,city,description,health_condition,vaccination_status,pregnancy_status,listing_status,verification_status,rejection_reason,created_at,updated_at,profiles!cow_listings_seller_id_fkey(full_name,email,is_verified,is_suspended),cow_images(image_url,is_primary,display_order)',
    )
    .order('created_at', { ascending: false })
    .limit(100)
  if (status) query = query.eq('listing_status', status)
  const { data, error } = await query
  if (error) throw error
  return (data || []) as unknown as AdminListing[]
}

export async function reviewListing(
  id: string,
  decision: 'approved' | 'rejected',
  reason?: string,
) {
  await assertAdmin()
  const { error } = await supabase!.rpc('admin_review_listing', {
    target_listing: id,
    decision,
    review_reason: reason || null,
  })
  if (error) throw error
}

export async function deleteAdminListing(id: string) {
  await assertAdmin()
  const { error } = await supabase!.from('cow_listings').delete().eq('id', id)
  if (error) throw error
}

export async function setSellerVerification(id: string, verified: boolean) {
  await assertAdmin()
  const { error } = await supabase!.rpc('admin_set_seller_verification', {
    target_user: id,
    should_verify: verified,
  })
  if (error) throw error
}

export async function reviewSellerVerification(
  id: string,
  decision: 'approved' | 'rejected',
  reason?: string,
) {
  await assertAdmin()
  const { error } = await supabase!.rpc('admin_review_verification', {
    target_request: id,
    decision,
    review_reason: reason || null,
  })
  if (error) throw error
}

export async function getAdminUsers(search = '') {
  await assertAdmin()
  let query = supabase!
    .from('profiles')
    .select(
      'id,full_name,email,phone_number,role,district,city,is_verified,is_suspended,suspension_reason,created_at',
    )
    .order('created_at', { ascending: false })
    .limit(100)
  const cleanSearch = search.replace(/[%_\\,()"'*]/g, ' ').trim()
  if (cleanSearch) {
    query = query.or(
      `full_name.ilike.%${cleanSearch}%,email.ilike.%${cleanSearch}%,phone_number.ilike.%${cleanSearch}%`,
    )
  }
  const { data, error } = await query
  if (error) throw error
  return data || []
}

export async function setUserSuspension(id: string, suspended: boolean, reason?: string) {
  await assertAdmin()
  const { error } = await supabase!.rpc('admin_set_user_suspension', {
    target_user: id,
    should_suspend: suspended,
    suspension_reason: reason || null,
  })
  if (error) throw error
}

export async function grantUserRole(userId: string, role: 'user' | 'admin') {
  await assertAdmin()
  const { error } = await supabase!.rpc('admin_grant_role', {
    target_user: userId,
    new_role: role,
  })
  if (error) throw error
}

export async function getAdminTransactions() {
  await assertAdmin()
  const { data, error } = await supabase!
    .from('transactions')
    .select(
      'id,asking_price_lkr,agreed_price_lkr,commission_amount_lkr,total_amount_lkr,transaction_status,payment_status,created_at,updated_at,cow_listings(title),buyer:profiles!transactions_buyer_id_fkey(full_name),seller:profiles!transactions_seller_id_fkey(full_name)',
    )
    .order('updated_at', { ascending: false })
    .limit(100)
  if (error) throw error
  return data || []
}

export async function getCommissionSettings(): Promise<CommissionBracket[]> {
  await assertAdmin()
  const { data, error } = await supabase!
    .from('commission_settings')
    .select('id,minimum_price_lkr,maximum_price_lkr,commission_percentage,condition_adjustment,is_active')
    .order('minimum_price_lkr')
  if (error) throw error
  return (data || []) as CommissionBracket[]
}

export async function createCommissionBracket(bracket: {
  minimum_price_lkr: number
  maximum_price_lkr: number | null
  commission_percentage: number
}) {
  await assertAdmin()
  const { error } = await supabase!.from('commission_settings').insert({
    minimum_price_lkr: bracket.minimum_price_lkr,
    maximum_price_lkr: bracket.maximum_price_lkr,
    commission_percentage: bracket.commission_percentage,
    is_active: true,
  })
  if (error) throw error
}

export async function toggleCommissionBracket(id: string, isActive: boolean) {
  await assertAdmin()
  const { error } = await supabase!
    .from('commission_settings')
    .update({ is_active: isActive })
    .eq('id', id)
  if (error) throw error
}

export async function deleteCommissionBracket(id: string) {
  await assertAdmin()
  const { error } = await supabase!.from('commission_settings').delete().eq('id', id)
  if (error) throw error
}

export async function getPlatformSettings(): Promise<PlatformSettingRow[]> {
  await assertAdmin()
  const { data, error } = await supabase!
    .from('platform_settings')
    .select('key,value,description,updated_at')
    .order('key')
  if (error) throw error
  return (data || []) as PlatformSettingRow[]
}

export async function savePlatformSetting(
  key: string,
  value: unknown,
  description?: string,
) {
  await assertAdmin()
  const { error } = await supabase!.rpc('admin_set_platform_setting', {
    setting_key: key,
    setting_value: value,
    setting_description: description || null,
  })
  if (error) throw error
}

export async function getAdminAuditLogs(): Promise<AuditLogRow[]> {
  await assertAdmin()
  const { data, error } = await supabase!
    .from('admin_audit_logs')
    .select(
      'id,action_type,target_entity,target_id,reason,created_at,admin:profiles!admin_audit_logs_admin_id_fkey(full_name,email)',
    )
    .order('created_at', { ascending: false })
    .limit(40)
  if (error) throw error
  return (data || []) as unknown as AuditLogRow[]
}

export async function getAdminReports(status?: string) {
  await assertAdmin()
  let query = supabase!
    .from('user_reports')
    .select(
      'id,category,description,status,resolution_notes,created_at,updated_at,reported_user_id,reported_listing_id,reported_conversation_id,reporter:profiles!user_reports_reported_by_fkey(full_name,email),reported_user:profiles!user_reports_reported_user_id_fkey(full_name,email),reported_listing:cow_listings!user_reports_reported_listing_id_fkey(title)',
    )
    .order('created_at', { ascending: false })
    .limit(100)
  if (status) query = query.eq('status', status)
  const { data, error } = await query
  if (error) throw error
  return (data || []) as unknown as AdminReport[]
}

export async function reviewAdminReport(
  reportId: string,
  nextStatus: 'resolved' | 'dismissed' | 'investigating',
  resolution?: string,
) {
  await assertAdmin()
  const { error } = await supabase!.rpc('admin_update_report', {
    target_report: reportId,
    next_status: nextStatus,
    resolution: resolution || null,
  })
  if (error) throw error
}
