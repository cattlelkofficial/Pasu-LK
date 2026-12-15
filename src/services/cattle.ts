import { supabase } from '../lib/supabase'
import { cattle as previewCattle, type Cattle } from '../data'

type ListingRow = {
  id: string
  seller_id?: string
  title: string
  breed: string
  gender: string
  date_of_birth?: string | null
  estimated_age_months: number | null
  asking_price_lkr: number
  daily_yield_liters: number
  morning_yield_liters?: number
  evening_yield_liters?: number
  district: string
  city: string
  description: string
  health_condition: string
  vaccination_status: string
  pregnancy_status?: string | null
  veterinary_inspection_status?: string
  listing_status?: string
  rejection_reason?: string | null
  created_at?: string
  cow_images?: { id?: string; image_url: string; is_primary: boolean; display_order: number }[]
  // An aliased embed is typed as an array by the client, so accept either shape.
  seller?: SellerProfile | SellerProfile[] | null
}

type SellerProfile = { full_name: string | null; is_verified: boolean | null }

export type CattleDetail = Cattle & {
  sellerId?: string
  listingStatus?: string
  rejectionReason?: string | null
  pregnancy?: string | null
  morningYield?: number
  eveningYield?: number
  veterinaryStatus?: string
  dateOfBirth?: string | null
  createdAt?: string
}

const isUUID = (value: string) =>
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(value)

// cow_listings points at profiles twice (seller_id and field_agent_id), so the
// seller embed has to name the foreign key or PostgREST rejects the query as
// ambiguous. The public catalogue carries the seller's public name and
// verification flag only: the phone number is fetched separately, and only for
// the listing's owner or an administrator.
const LISTING_COLUMNS =
  'id,seller_id,title,breed,gender,estimated_age_months,asking_price_lkr,daily_yield_liters,district,city,description,health_condition,vaccination_status,cow_images(image_url,is_primary,display_order),seller:profiles!cow_listings_seller_id_fkey(full_name,is_verified)'

const LISTING_DETAIL_COLUMNS =
  'id,seller_id,title,breed,gender,date_of_birth,estimated_age_months,asking_price_lkr,daily_yield_liters,morning_yield_liters,evening_yield_liters,district,city,description,health_condition,vaccination_status,pregnancy_status,veterinary_inspection_status,listing_status,rejection_reason,created_at,cow_images(id,image_url,is_primary,display_order),seller:profiles!cow_listings_seller_id_fkey(full_name,is_verified)'

function toCattle(row: ListingRow): CattleDetail {
  const seller = Array.isArray(row.seller) ? row.seller[0] : row.seller
  const sortedImages = [...(row.cow_images || [])].sort(
    (a, b) => Number(b.is_primary) - Number(a.is_primary) || a.display_order - b.display_order,
  )
  const imageUrls = sortedImages.map(img => img.image_url).filter(Boolean)
  const primaryImage = imageUrls[0] || ''
  const ageMonths = row.estimated_age_months ?? 0
  return {
    id: row.id,
    sellerId: row.seller_id,
    title: row.title,
    breed: row.breed,
    gender: row.gender,
    age: Math.round(ageMonths / 12),
    ageMonths,
    district: row.district,
    city: row.city,
    dailyYield: Number(row.daily_yield_liters || 0),
    morningYield: row.morning_yield_liters !== undefined ? Number(row.morning_yield_liters) : undefined,
    eveningYield: row.evening_yield_liters !== undefined ? Number(row.evening_yield_liters) : undefined,
    price: Number(row.asking_price_lkr),
    health: row.health_condition,
    vaccination: row.vaccination_status,
    pregnancy: row.pregnancy_status ?? null,
    veterinaryStatus: row.veterinary_inspection_status,
    listingStatus: row.listing_status,
    rejectionReason: row.rejection_reason ?? null,
    dateOfBirth: row.date_of_birth ?? null,
    createdAt: row.created_at,
    seller: seller?.full_name?.trim() || 'Pasu seller',
    phone: '',
    sellerVerified: Boolean(seller?.is_verified),
    image: primaryImage,
    images: imageUrls.length > 0 ? imageUrls : primaryImage ? [primaryImage] : [],
    description: row.description,
  }
}

export type SellerContact = { name: string; phone: string }

// The seller's phone number is deliberately absent from the public catalogue.
// This calls a security-definer function that only returns a row when the caller
// owns the listing or is an administrator, so nobody else can read the number.
export async function fetchSellerContact(cowId: string): Promise<SellerContact | null> {
  if (!supabase || !cowId || !isUUID(cowId)) return null
  const { data: sessionData } = await supabase.auth.getSession()
  if (!sessionData.session) return null
  const { data, error } = await supabase.rpc('seller_contact', { target_listing: cowId })
  if (error) throw error
  const row = (Array.isArray(data) ? data[0] : data) as
    | { full_name: string | null; phone_number: string | null }
    | undefined
  if (!row?.phone_number) return null
  return { name: row.full_name?.trim() || '', phone: row.phone_number.trim() }
}

export async function fetchApprovedCattle(): Promise<Cattle[] | null> {
  if (!supabase) return null
  const { data, error } = await supabase
    .from('cow_listings')
    .select(LISTING_COLUMNS)
    .eq('listing_status', 'approved')
    .order('created_at', { ascending: false })
  if (error) throw error
  return (data as ListingRow[]).map(toCattle)
}

export async function fetchCattleById(id: string): Promise<CattleDetail | null> {
  if (!id) return null
  if (!supabase) {
    return previewCattle.find(item => item.id === id) || null
  }
  if (!isUUID(id)) return null
  const { data, error } = await supabase
    .from('cow_listings')
    .select(LISTING_DETAIL_COLUMNS)
    .eq('id', id)
    .maybeSingle()
  if (error) throw error
  if (!data) return null
  return toCattle(data as ListingRow)
}

// PostgREST parses the inside of an `or` filter itself, so a term containing a
// comma, parenthesis, double quote or LIKE wildcard made the whole request fail
// with a 400 and the marketplace went blank. Keep the words the buyer typed and
// drop the filter syntax.
function searchPattern(term: string) {
  return term
    .replace(/[%_\\,()"'*]/g, ' ')
    .replace(/\s+/g, ' ')
    .trim()
}

export async function searchApprovedCattle(filters: {
  query?: string
  district?: string
  city?: string
  breed?: string
  gender?: string
  minPrice?: number
  maxPrice?: number
  minYield?: number
  minAgeMonths?: number
  maxAgeMonths?: number
}) {
  if (!supabase) return null
  let request = supabase.from('cow_listings').select(LISTING_COLUMNS).eq('listing_status', 'approved')
  const term = filters.query ? searchPattern(filters.query) : ''
  if (term)
    request = request.or(
      `title.ilike."%${term}%",breed.ilike."%${term}%",city.ilike."%${term}%",district.ilike."%${term}%"`,
    )
  if (filters.district) request = request.eq('district', filters.district)
  if (filters.city) request = request.ilike('city', `%${filters.city}%`)
  if (filters.breed) request = request.eq('breed', filters.breed)
  if (filters.gender) request = request.eq('gender', filters.gender)
  if (filters.minPrice !== undefined) request = request.gte('asking_price_lkr', filters.minPrice)
  if (filters.maxPrice !== undefined) request = request.lte('asking_price_lkr', filters.maxPrice)
  if (filters.minYield !== undefined) request = request.gte('daily_yield_liters', filters.minYield)
  if (filters.minAgeMonths !== undefined) request = request.gte('estimated_age_months', filters.minAgeMonths)
  if (filters.maxAgeMonths !== undefined) request = request.lte('estimated_age_months', filters.maxAgeMonths)
  const { data, error } = await request.order('created_at', { ascending: false }).limit(100)
  if (error) throw error
  return (data as ListingRow[]).map(toCattle)
}

export async function fetchPlatformSetting<T = unknown>(key: string): Promise<T | null> {
  if (!supabase) return null
  const { data, error } = await supabase.rpc('platform_setting', { setting_key: key })
  if (error) return null
  return (data ?? null) as T | null
}

export async function reportListing(listingId: string, category: string, description: string) {
  if (!supabase) throw new Error('Sign in with an active account to report a listing.')
  if (!isUUID(listingId)) throw new Error('Only live marketplace listings can be reported.')
  const trimmed = description.trim()
  if (trimmed.length < 2) throw new Error('Please explain why you are reporting this listing.')
  const { data: userData, error: userError } = await supabase.auth.getUser()
  if (userError || !userData.user) throw userError || new Error('Sign in to report a listing.')
  const { error } = await supabase.from('user_reports').insert({
    reported_listing_id: listingId,
    reported_by: userData.user.id,
    category,
    description: trimmed,
  })
  if (error) throw error
}
