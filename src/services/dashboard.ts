import { supabase } from '../lib/supabase'
import { cattle } from '../data'

export type DashboardSummary = {
  favourites: number
  listings: number
  pendingListings: number
  openEnquiries: number
  unreadMessages: number
  activeTransactions: number
  completedTransactions: number
  completedValue: number
}

export type ListingRow = {
  id: string
  title: string
  breed: string
  gender?: string
  estimated_age_months?: number | null
  asking_price_lkr: number
  daily_yield_liters: number
  district: string
  city: string
  listing_status: string
  verification_status: string
  rejection_reason: string | null
  created_at: string
  updated_at: string
  cow_images?: { image_url: string; is_primary: boolean; display_order: number }[]
}

const LOCAL_LISTINGS_KEY = 'pasu_local_listings'
const LOCAL_FAVS_KEY = 'pasu_local_favourites'

function getLocalListings(): ListingRow[] {
  try {
    return JSON.parse(localStorage.getItem(LOCAL_LISTINGS_KEY) || '[]')
  } catch {
    return []
  }
}

function getLocalFavIds(): string[] {
  try {
    return JSON.parse(localStorage.getItem(LOCAL_FAVS_KEY) || '[]')
  } catch {
    return []
  }
}

async function requireUserId(): Promise<string | null> {
  if (!supabase) return null
  const { data, error } = await supabase.auth.getUser()
  if (error) throw error
  if (!data.user) throw new Error('Your session has expired. Please sign in again.')
  return data.user.id
}

export async function getDashboardSummary(): Promise<DashboardSummary | null> {
  if (!supabase) {
    const localListings = getLocalListings()
    const localFavs = getLocalFavIds()
    return {
      favourites: localFavs.length,
      listings: localListings.length,
      pendingListings: localListings.filter(item => item.listing_status === 'pending').length,
      openEnquiries: 0,
      unreadMessages: 0,
      activeTransactions: 0,
      completedTransactions: 0,
      completedValue: 0,
    }
  }

  const userId = await requireUserId()
  if (!userId) return null

  const [favourites, listings, pending, received, sent, transactions, messages, receipts] =
    await Promise.all([
      supabase.from('favourites').select('id', { count: 'exact', head: true }).eq('user_id', userId),
      supabase.from('cow_listings').select('id', { count: 'exact', head: true }).eq('seller_id', userId),
      supabase
        .from('cow_listings')
        .select('id', { count: 'exact', head: true })
        .eq('seller_id', userId)
        .eq('listing_status', 'pending'),
      supabase
        .from('enquiries')
        .select('id', { count: 'exact', head: true })
        .eq('seller_id', userId)
        .neq('enquiry_status', 'closed'),
      supabase
        .from('enquiries')
        .select('id', { count: 'exact', head: true })
        .eq('buyer_id', userId)
        .neq('enquiry_status', 'closed'),
      supabase
        .from('transactions')
        .select('transaction_status,agreed_price_lkr')
        .or(`buyer_id.eq.${userId},seller_id.eq.${userId}`),
      supabase
        .from('messages')
        .select('id,sender_id')
        .or(`sender_id.neq.${userId},sender_id.is.null`),
      supabase.from('message_read_receipts').select('message_id').eq('user_id', userId),
    ])

  for (const result of [
    favourites,
    listings,
    pending,
    received,
    sent,
    transactions,
    messages,
    receipts,
  ]) {
    if (result.error) throw result.error
  }

  const readIds = new Set((receipts.data || []).map(row => row.message_id))
  const unreadMessages = (messages.data || []).filter(row => !readIds.has(row.id)).length
  const transactionRows = (transactions.data || []) as {
    transaction_status: string
    agreed_price_lkr: number | null
  }[]

  return {
    favourites: favourites.count || 0,
    listings: listings.count || 0,
    pendingListings: pending.count || 0,
    openEnquiries: (received.count || 0) + (sent.count || 0),
    unreadMessages,
    activeTransactions: transactionRows.filter(
      row => !['completed', 'cancelled'].includes(row.transaction_status),
    ).length,
    completedTransactions: transactionRows.filter(row => row.transaction_status === 'completed').length,
    completedValue: transactionRows
      .filter(row => row.transaction_status === 'completed')
      .reduce((total, row) => total + Number(row.agreed_price_lkr || 0), 0),
  }
}

export async function getMyListings(): Promise<ListingRow[]> {
  if (!supabase) return getLocalListings()
  const userId = await requireUserId()
  if (!userId) return []
  const { data, error } = await supabase
    .from('cow_listings')
    .select(
      'id,title,breed,gender,estimated_age_months,asking_price_lkr,daily_yield_liters,district,city,listing_status,verification_status,rejection_reason,created_at,updated_at,cow_images(image_url,is_primary,display_order)',
    )
    .eq('seller_id', userId)
    .order('created_at', { ascending: false })
  if (error) throw error
  return (data || []) as ListingRow[]
}

export async function getSavedListings() {
  if (!supabase) {
    const favIds = getLocalFavIds()
    return cattle
      .filter(cow => favIds.includes(cow.id))
      .map(cow => ({
        id: cow.id,
        cow_listing_id: cow.id,
        cow_listings: {
          id: cow.id,
          title: cow.title,
          breed: cow.breed,
          gender: cow.gender,
          estimated_age_months: cow.age * 12,
          asking_price_lkr: cow.price,
          daily_yield_liters: cow.dailyYield,
          district: cow.district,
          city: cow.city,
          description: cow.description,
          health_condition: cow.health,
          vaccination_status: cow.vaccination,
          listing_status: 'approved',
          cow_images: cow.image ? [{ image_url: cow.image, is_primary: true, display_order: 0 }] : [],
        },
      }))
  }

  const userId = await requireUserId()
  if (!userId) return []
  const { data, error } = await supabase
    .from('favourites')
    .select(
      'id,cow_listing_id,cow_listings(id,title,breed,gender,estimated_age_months,asking_price_lkr,daily_yield_liters,district,city,description,health_condition,vaccination_status,listing_status,cow_images(image_url,is_primary,display_order))',
    )
    .eq('user_id', userId)
    .order('created_at', { ascending: false })
  if (error) throw error
  return (data || []).filter(row => Boolean(row.cow_listings))
}

export async function getMyTransactions() {
  if (!supabase) return []
  const userId = await requireUserId()
  if (!userId) return []
  const { data, error } = await supabase
    .from('transactions')
    .select(
      'id,listing_id,buyer_id,seller_id,asking_price_lkr,agreed_price_lkr,commission_amount_lkr,total_amount_lkr,transaction_status,payment_status,created_at,updated_at,cow_listings(title)',
    )
    .or(`buyer_id.eq.${userId},seller_id.eq.${userId}`)
    .order('updated_at', { ascending: false })
  if (error) throw error
  return (data || []).map(row => ({
    ...row,
    viewer_role: row.buyer_id === userId ? 'Buyer' : 'Seller',
  }))
}

export async function createListingOffer(
  listingId: string,
  sellerId: string,
  askingPrice: number,
  offeredPrice: number,
) {
  if (!supabase) throw new Error('Offers require an active marketplace session.')
  const userId = await requireUserId()
  if (!userId) throw new Error('You must be signed in to submit an offer.')
  if (userId === sellerId) throw new Error('You cannot submit an offer on your own listing.')
  if (!Number.isFinite(offeredPrice) || offeredPrice <= 0) {
    throw new Error('Offer price must be greater than LKR 0.')
  }

  const { data, error } = await supabase
    .from('transactions')
    .insert({
      listing_id: listingId,
      buyer_id: userId,
      seller_id: sellerId,
      asking_price_lkr: askingPrice,
      agreed_price_lkr: offeredPrice,
      commission_amount_lkr: 0,
      commission_rate_snapshot: 0,
      total_amount_lkr: offeredPrice,
      transaction_status: 'negotiation',
      payment_status: 'pending',
    })
    .select('id')
    .single()
  if (error) throw error
  return data.id as string
}

export async function getMyEnquiries() {
  if (!supabase) return []
  const userId = await requireUserId()
  if (!userId) return []
  const { data, error } = await supabase
    .from('enquiries')
    .select(
      'id,buyer_id,seller_id,cow_listing_id,message,enquiry_status,created_at,cow_listings(title,asking_price_lkr),buyer:profiles!enquiries_buyer_id_fkey(full_name),seller:profiles!enquiries_seller_id_fkey(full_name)',
    )
    .or(`buyer_id.eq.${userId},seller_id.eq.${userId}`)
    .order('created_at', { ascending: false })
  if (error) throw error
  return (data || []).map(row => ({
    ...row,
    viewer_role: row.buyer_id === userId ? 'Sent' : 'Received',
  }))
}

export async function createEnquiry(listingId: string, sellerId: string, message: string) {
  if (!supabase) throw new Error('Enquiries require an active marketplace session.')
  const userId = await requireUserId()
  if (!userId) throw new Error('You must be signed in to send an enquiry.')
  const trimmed = message.trim()
  if (!trimmed || trimmed.length > 2000) {
    throw new Error('Enquiry message must be between 1 and 2000 characters.')
  }
  const { error } = await supabase.from('enquiries').insert({
    buyer_id: userId,
    seller_id: sellerId,
    cow_listing_id: listingId,
    message: trimmed,
    enquiry_status: 'open',
  })
  if (error) throw error
}

export async function updateEnquiryStatus(
  enquiryId: string,
  status: 'open' | 'replied' | 'closed',
) {
  if (!supabase) return
  const { error } = await supabase
    .from('enquiries')
    .update({ enquiry_status: status })
    .eq('id', enquiryId)
  if (error) throw error
}

export async function getUnreadNotificationCount() {
  if (!supabase) return 0
  const { data: sessionData } = await supabase.auth.getSession()
  const userId = sessionData.session?.user?.id
  if (!userId) return 0
  const { count, error } = await supabase
    .from('notifications')
    .select('id', { count: 'exact', head: true })
    .eq('user_id', userId)
    .eq('is_read', false)
  if (error) return 0
  return count || 0
}

export async function getNotifications() {
  if (!supabase) return []
  const userId = await requireUserId()
  if (!userId) return []
  const { data, error } = await supabase
    .from('notifications')
    .select('id,title,message,notification_type,is_read,created_at')
    .eq('user_id', userId)
    .order('created_at', { ascending: false })
    .limit(50)
  if (error) throw error
  return data || []
}

export async function markNotificationRead(notificationId: string) {
  if (!supabase) return
  const { error } = await supabase
    .from('notifications')
    .update({ is_read: true })
    .eq('id', notificationId)
  if (error) throw error
}

export async function markAllNotificationsRead() {
  if (!supabase) return
  const userId = await requireUserId()
  if (!userId) return
  const { error } = await supabase
    .from('notifications')
    .update({ is_read: true })
    .eq('user_id', userId)
    .eq('is_read', false)
  if (error) throw error
}
