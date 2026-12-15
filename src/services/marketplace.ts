import { supabase } from '../lib/supabase'

export type NewListing = {
  title: string
  breed: string
  gender: 'Female' | 'Male'
  ageMonths: number
  price: number
  dailyYield: number
  morningYield?: number
  eveningYield?: number
  dateOfBirth?: string | null
  district: string
  city: string
  description: string
  health: string
  vaccination: string
  pregnancy: string
}

export type EditableListing = NewListing & {
  id: string
  listingStatus: string
  rejectionReason: string | null
  images: { id: string; image_url: string; is_primary: boolean; display_order: number }[]
}

const LOCAL_LISTINGS_KEY = 'pasu_local_listings'
const LOCAL_FAVS_KEY = 'pasu_local_favourites'
const MAX_IMAGE_BYTES = 10 * 1024 * 1024
const isUUID = (value: string) =>
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(value)

function readFileAsDataUrl(file: File): Promise<string> {
  return new Promise((resolve, reject) => {
    const reader = new FileReader()
    reader.onload = () => resolve(String(reader.result || ''))
    reader.onerror = () => reject(new Error(`Could not read ${file.name}.`))
    reader.readAsDataURL(file)
  })
}

function validateListingFields(listing: NewListing, photoCount: number, maxPhotos = 6) {
  const title = listing.title.trim()
  if (title.length < 2 || title.length > 120) {
    throw new Error('Listing title must be between 2 and 120 characters.')
  }
  if (!listing.breed.trim()) throw new Error('Select or enter a breed.')
  if (!listing.district.trim() || !listing.city.trim()) {
    throw new Error('Select a district and enter the city or area.')
  }
  if (!Number.isFinite(listing.price) || listing.price <= 0) {
    throw new Error('Asking price must be greater than LKR 0.')
  }
  if (!Number.isFinite(listing.ageMonths) || listing.ageMonths < 0 || listing.ageMonths > 360) {
    throw new Error('Age must be between 0 and 30 years.')
  }
  if (!Number.isFinite(listing.dailyYield) || listing.dailyYield < 0) {
    throw new Error('Daily milk yield cannot be negative.')
  }
  if (photoCount > maxPhotos) {
    throw new Error(`You can attach up to ${maxPhotos} photos per listing.`)
  }
}

function validatePhotos(photos: File[]) {
  for (const photo of photos) {
    if (!photo.type.startsWith('image/')) {
      throw new Error(`"${photo.name}" is not a supported image file.`)
    }
    if (photo.size > MAX_IMAGE_BYTES) {
      throw new Error(`"${photo.name}" exceeds the 10 MB photo size limit.`)
    }
  }
}

async function getMaxListingImages(): Promise<number> {
  if (!supabase) return 6
  try {
    const { data } = await supabase.rpc('platform_setting', { setting_key: 'max_listing_images' })
    const parsed = Number(data)
    if (Number.isFinite(parsed) && parsed >= 1 && parsed <= 12) return parsed
  } catch {
    /* fallback to default */
  }
  return 6
}

export async function createListing(
  listing: NewListing,
  photos: File[],
  options?: { asDraft?: boolean },
): Promise<string> {
  const maxPhotos = await getMaxListingImages()
  validateListingFields(listing, photos.length, maxPhotos)
  validatePhotos(photos)

  const targetStatus = options?.asDraft ? 'draft' : 'pending'

  if (supabase) {
    const { data: userData, error: userError } = await supabase.auth.getUser()
    if (userError || !userData.user) {
      throw userError || new Error('You must be signed in to create a listing.')
    }

    const { data, error } = await supabase
      .from('cow_listings')
      .insert({
        seller_id: userData.user.id,
        title: listing.title.trim(),
        breed: listing.breed.trim(),
        gender: listing.gender,
        date_of_birth: listing.dateOfBirth || null,
        estimated_age_months: Math.round(listing.ageMonths),
        asking_price_lkr: listing.price,
        daily_yield_liters: listing.dailyYield,
        morning_yield_liters: listing.morningYield ?? 0,
        evening_yield_liters: listing.eveningYield ?? 0,
        district: listing.district.trim(),
        city: listing.city.trim(),
        description: listing.description.trim(),
        health_condition: listing.health,
        vaccination_status: listing.vaccination,
        pregnancy_status: listing.pregnancy,
        listing_status: targetStatus,
        verification_status: 'pending',
      })
      .select('id')
      .single()

    if (error) {
      if (error.code === '42501') {
        throw new Error(
          'Complete your profile (name, email, phone, district, and city) before publishing a listing.',
        )
      }
      throw error
    }

    const uploadedPaths: string[] = []
    try {
      for (const [index, photo] of photos.entries()) {
        const safeName = photo.name.replace(/[^a-zA-Z0-9._-]/g, '_')
        const path = `${userData.user.id}/${data.id}/${Date.now()}-${index}-${safeName}`
        const upload = await supabase.storage
          .from('cattle-images')
          .upload(path, photo, { contentType: photo.type, upsert: false })
        if (upload.error) throw upload.error
        uploadedPaths.push(path)

        const { data: publicUrl } = supabase.storage.from('cattle-images').getPublicUrl(path)
        const imageInsert = await supabase.from('cow_images').insert({
          cow_listing_id: data.id,
          image_url: publicUrl.publicUrl,
          is_primary: index === 0,
          display_order: index,
        })
        if (imageInsert.error) throw imageInsert.error
      }
    } catch (uploadIssue) {
      if (uploadedPaths.length) {
        await supabase.storage.from('cattle-images').remove(uploadedPaths).catch(() => undefined)
      }
      throw new Error(
        `Listing was saved as a draft/record, but a photo upload failed: ${
          uploadIssue instanceof Error ? uploadIssue.message : 'Unknown storage error'
        }. Edit the listing to attach photos again.`,
      )
    }

    return data.id as string
  }

  // Offline preview fallback (only when Supabase is not configured)
  const mockId = 'local-' + crypto.randomUUID()
  const imageUrls = await Promise.all(photos.map(readFileAsDataUrl))
  const localListing = {
    id: mockId,
    title: listing.title.trim(),
    breed: listing.breed.trim(),
    gender: listing.gender,
    estimated_age_months: Math.round(listing.ageMonths),
    asking_price_lkr: listing.price,
    daily_yield_liters: listing.dailyYield,
    morning_yield_liters: listing.morningYield ?? 0,
    evening_yield_liters: listing.eveningYield ?? 0,
    district: listing.district.trim(),
    city: listing.city.trim(),
    description: listing.description.trim(),
    health_condition: listing.health,
    vaccination_status: listing.vaccination,
    pregnancy_status: listing.pregnancy,
    listing_status: targetStatus,
    verification_status: 'pending',
    rejection_reason: null,
    created_at: new Date().toISOString(),
    updated_at: new Date().toISOString(),
    cow_images: imageUrls.map((url, index) => ({
      id: `local-img-${index}`,
      image_url: url,
      is_primary: index === 0,
      display_order: index,
    })),
  }
  const existing = JSON.parse(localStorage.getItem(LOCAL_LISTINGS_KEY) || '[]')
  existing.unshift(localListing)
  localStorage.setItem(LOCAL_LISTINGS_KEY, JSON.stringify(existing))
  return mockId
}

export async function getEditableListing(listingId: string): Promise<EditableListing | null> {
  if (!supabase) {
    const existing = JSON.parse(localStorage.getItem(LOCAL_LISTINGS_KEY) || '[]') as Record<string, unknown>[]
    const found = existing.find(item => item.id === listingId)
    if (!found) return null
    return {
      id: String(found.id),
      title: String(found.title || ''),
      breed: String(found.breed || 'Jersey Cross'),
      gender: (found.gender === 'Male' ? 'Male' : 'Female') as 'Female' | 'Male',
      ageMonths: Number(found.estimated_age_months ?? 48),
      price: Number(found.asking_price_lkr || 0),
      dailyYield: Number(found.daily_yield_liters || 0),
      morningYield: Number(found.morning_yield_liters || 0),
      eveningYield: Number(found.evening_yield_liters || 0),
      dateOfBirth: (found.date_of_birth as string | null) ?? null,
      district: String(found.district || ''),
      city: String(found.city || ''),
      description: String(found.description || ''),
      health: String(found.health_condition || 'Good'),
      vaccination: String(found.vaccination_status || 'Up to date'),
      pregnancy: String(found.pregnancy_status || 'Not applicable'),
      listingStatus: String(found.listing_status || 'draft'),
      rejectionReason: (found.rejection_reason as string | null) ?? null,
      images: (found.cow_images as EditableListing['images']) || [],
    }
  }

  if (!isUUID(listingId)) return null
  const { data: userData, error: userError } = await supabase.auth.getUser()
  if (userError || !userData.user) throw userError || new Error('Sign in to edit listings.')

  const { data, error } = await supabase
    .from('cow_listings')
    .select(
      'id,title,breed,gender,date_of_birth,estimated_age_months,asking_price_lkr,daily_yield_liters,morning_yield_liters,evening_yield_liters,district,city,description,health_condition,vaccination_status,pregnancy_status,listing_status,rejection_reason,cow_images(id,image_url,is_primary,display_order)',
    )
    .eq('id', listingId)
    .eq('seller_id', userData.user.id)
    .maybeSingle()

  if (error) throw error
  if (!data) return null

  const sortedImages = [...(data.cow_images || [])].sort(
    (a, b) => Number(b.is_primary) - Number(a.is_primary) || a.display_order - b.display_order,
  )

  return {
    id: data.id,
    title: data.title,
    breed: data.breed,
    gender: data.gender as 'Female' | 'Male',
    ageMonths: data.estimated_age_months ?? 0,
    price: Number(data.asking_price_lkr),
    dailyYield: Number(data.daily_yield_liters),
    morningYield: Number(data.morning_yield_liters || 0),
    eveningYield: Number(data.evening_yield_liters || 0),
    dateOfBirth: data.date_of_birth,
    district: data.district,
    city: data.city,
    description: data.description,
    health: data.health_condition,
    vaccination: data.vaccination_status,
    pregnancy: data.pregnancy_status || 'Not applicable',
    listingStatus: data.listing_status,
    rejectionReason: data.rejection_reason,
    images: sortedImages,
  }
}

export async function updateListing(
  listingId: string,
  listing: NewListing,
  options: {
    newPhotos: File[]
    removedImageIds: string[]
    keptImageCount: number
    targetStatus: 'draft' | 'pending'
  },
) {
  const maxPhotos = await getMaxListingImages()
  validateListingFields(listing, options.keptImageCount + options.newPhotos.length, maxPhotos)
  validatePhotos(options.newPhotos)

  if (!supabase) {
    const existing = JSON.parse(localStorage.getItem(LOCAL_LISTINGS_KEY) || '[]') as Record<string, unknown>[]
    const extraUrls = await Promise.all(options.newPhotos.map(readFileAsDataUrl))
    const next = existing.map(item => {
      if (item.id !== listingId) return item
      const kept = ((item.cow_images as EditableListing['images']) || []).filter(
        img => !options.removedImageIds.includes(img.id),
      )
      const added = extraUrls.map((url, idx) => ({
        id: `local-img-${Date.now()}-${idx}`,
        image_url: url,
        is_primary: kept.length === 0 && idx === 0,
        display_order: kept.length + idx,
      }))
      return {
        ...item,
        title: listing.title.trim(),
        breed: listing.breed.trim(),
        gender: listing.gender,
        estimated_age_months: Math.round(listing.ageMonths),
        asking_price_lkr: listing.price,
        daily_yield_liters: listing.dailyYield,
        morning_yield_liters: listing.morningYield ?? 0,
        evening_yield_liters: listing.eveningYield ?? 0,
        district: listing.district.trim(),
        city: listing.city.trim(),
        description: listing.description.trim(),
        health_condition: listing.health,
        vaccination_status: listing.vaccination,
        pregnancy_status: listing.pregnancy,
        listing_status: options.targetStatus,
        rejection_reason: options.targetStatus === 'pending' ? null : item.rejection_reason,
        updated_at: new Date().toISOString(),
        cow_images: [...kept, ...added],
      }
    })
    localStorage.setItem(LOCAL_LISTINGS_KEY, JSON.stringify(next))
    return
  }

  const { data: userData, error: userError } = await supabase.auth.getUser()
  if (userError || !userData.user) throw userError || new Error('You must be signed in.')

  const updatePayload: Record<string, unknown> = {
    title: listing.title.trim(),
    breed: listing.breed.trim(),
    gender: listing.gender,
    date_of_birth: listing.dateOfBirth || null,
    estimated_age_months: Math.round(listing.ageMonths),
    asking_price_lkr: listing.price,
    daily_yield_liters: listing.dailyYield,
    morning_yield_liters: listing.morningYield ?? 0,
    evening_yield_liters: listing.eveningYield ?? 0,
    district: listing.district.trim(),
    city: listing.city.trim(),
    description: listing.description.trim(),
    health_condition: listing.health,
    vaccination_status: listing.vaccination,
    pregnancy_status: listing.pregnancy,
    listing_status: options.targetStatus,
  }
  if (options.targetStatus === 'pending') {
    updatePayload.verification_status = 'pending'
    updatePayload.rejection_reason = null
  }

  const { error } = await supabase
    .from('cow_listings')
    .update(updatePayload)
    .eq('id', listingId)
    .eq('seller_id', userData.user.id)
  if (error) throw error

  if (options.removedImageIds.length > 0) {
    const { error: delError } = await supabase
      .from('cow_images')
      .delete()
      .in('id', options.removedImageIds)
      .eq('cow_listing_id', listingId)
    if (delError) throw delError
  }

  for (const [index, photo] of options.newPhotos.entries()) {
    const safeName = photo.name.replace(/[^a-zA-Z0-9._-]/g, '_')
    const path = `${userData.user.id}/${listingId}/${Date.now()}-${index}-${safeName}`
    const upload = await supabase.storage
      .from('cattle-images')
      .upload(path, photo, { contentType: photo.type, upsert: false })
    if (upload.error) throw upload.error
    const { data: publicUrl } = supabase.storage.from('cattle-images').getPublicUrl(path)
    const imageInsert = await supabase.from('cow_images').insert({
      cow_listing_id: listingId,
      image_url: publicUrl.publicUrl,
      is_primary: options.keptImageCount === 0 && index === 0,
      display_order: options.keptImageCount + index,
    })
    if (imageInsert.error) throw imageInsert.error
  }
}

export async function updateOwnListingStatus(
  listingId: string,
  nextStatus: 'draft' | 'pending' | 'inactive',
) {
  if (!supabase) {
    const existing = JSON.parse(localStorage.getItem(LOCAL_LISTINGS_KEY) || '[]') as Record<string, unknown>[]
    const next = existing.map(item =>
      item.id === listingId
        ? {
            ...item,
            listing_status: nextStatus,
            rejection_reason: nextStatus === 'pending' ? null : item.rejection_reason,
            updated_at: new Date().toISOString(),
          }
        : item,
    )
    localStorage.setItem(LOCAL_LISTINGS_KEY, JSON.stringify(next))
    return
  }

  const { data: userData, error: userError } = await supabase.auth.getUser()
  if (userError || !userData.user) throw userError || new Error('You must be signed in.')

  const payload: Record<string, unknown> = { listing_status: nextStatus }
  if (nextStatus === 'pending') {
    payload.verification_status = 'pending'
    payload.rejection_reason = null
  }
  const { data, error } = await supabase
    .from('cow_listings')
    .update(payload)
    .eq('id', listingId)
    .eq('seller_id', userData.user.id)
    .select('id')
    .maybeSingle()
  if (error) throw error
  if (!data?.id) {
    throw new Error('Listing not found or you do not have permission to update it.')
  }
}

export type ListingRemovalOutcome = 'deleted' | 'deactivated'

export function extractOwnedListingStoragePath(
  imageUrl: string,
  userId: string,
  listingId: string,
): string | null {
  const marker = '/cattle-images/'
  const markerIndex = imageUrl.indexOf(marker)
  if (markerIndex === -1) return null
  const rawPath = imageUrl.slice(markerIndex + marker.length).split('?')[0]
  if (!rawPath) return null
  const decoded = decodeURIComponent(rawPath)
  const expectedPrefix = `${userId}/${listingId}/`
  return decoded.startsWith(expectedPrefix) ? decoded : null
}

/**
 * Permanently removes a seller-owned listing and its scoped photos, falling back
 * to hiding it (`inactive`) when dependent buyer/order history prevents deletion.
 */
export async function removeOwnListing(listingId: string): Promise<ListingRemovalOutcome> {
  if (!supabase) {
    const existing = JSON.parse(localStorage.getItem(LOCAL_LISTINGS_KEY) || '[]') as Record<
      string,
      unknown
    >[]
    const next = existing.filter(item => item.id !== listingId)
    if (next.length === existing.length) {
      throw new Error('Listing not found or you do not have permission to remove it.')
    }
    localStorage.setItem(LOCAL_LISTINGS_KEY, JSON.stringify(next))
    return 'deleted'
  }

  const { data: userData, error: userError } = await supabase.auth.getUser()
  if (userError || !userData.user) throw userError || new Error('You must be signed in.')
  const userId = userData.user.id

  const { data: ownedListing, error: fetchError } = await supabase
    .from('cow_listings')
    .select('id,cow_images(image_url)')
    .eq('id', listingId)
    .eq('seller_id', userId)
    .maybeSingle()

  if (fetchError) throw fetchError
  if (!ownedListing) {
    throw new Error('Listing not found or you do not have permission to remove it.')
  }

  const storagePaths = ((ownedListing.cow_images as { image_url: string }[] | null) || [])
    .map(image => extractOwnedListingStoragePath(image.image_url, userId, listingId))
    .filter((path): path is string => Boolean(path))

  const { data: deletedRow, error: deleteError } = await supabase
    .from('cow_listings')
    .delete()
    .eq('id', listingId)
    .eq('seller_id', userId)
    .select('id')
    .maybeSingle()

  if (!deleteError && deletedRow?.id) {
    if (storagePaths.length > 0) {
      await supabase.storage
        .from('cattle-images')
        .remove(storagePaths)
        .catch(() => undefined)
    }
    return 'deleted'
  }

  const { data: hiddenRow, error: hideError } = await supabase
    .from('cow_listings')
    .update({ listing_status: 'inactive' })
    .eq('id', listingId)
    .eq('seller_id', userId)
    .select('id')
    .maybeSingle()

  if (hideError) throw hideError
  if (!hiddenRow?.id) {
    throw new Error('Unable to remove this listing right now. Please try again.')
  }
  return 'deactivated'
}

export async function getSavedListingIds(): Promise<string[]> {
  if (supabase) {
    const { data: sessionData } = await supabase.auth.getSession()
    const userId = sessionData.session?.user?.id
    if (!userId) return []
    const { data, error } = await supabase
      .from('favourites')
      .select('cow_listing_id')
      .eq('user_id', userId)
    if (error) throw error
    return (data || []).map(row => row.cow_listing_id)
  }
  return getLocalSavedListingIds()
}

function getLocalSavedListingIds(): string[] {
  try {
    return JSON.parse(localStorage.getItem(LOCAL_FAVS_KEY) || '[]')
  } catch {
    return []
  }
}

export async function toggleFavourite(listingId: string, saved: boolean) {
  if (supabase) {
    const { data, error: userError } = await supabase.auth.getUser()
    if (userError || !data.user) {
      throw new Error('Sign in to save cattle listings.')
    }
    if (!isUUID(listingId)) {
      throw new Error('Only live marketplace listings can be saved.')
    }
    if (saved) {
      const { error } = await supabase
        .from('favourites')
        .delete()
        .eq('user_id', data.user.id)
        .eq('cow_listing_id', listingId)
      if (error) throw error
    } else {
      const { error } = await supabase
        .from('favourites')
        .insert({ user_id: data.user.id, cow_listing_id: listingId })
      if (error && error.code !== '23505') throw error
    }
    return
  }

  const list = getLocalSavedListingIds()
  const next = saved ? list.filter(id => id !== listingId) : Array.from(new Set([...list, listingId]))
  localStorage.setItem(LOCAL_FAVS_KEY, JSON.stringify(next))
}
