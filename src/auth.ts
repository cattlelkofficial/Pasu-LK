import { useEffect, useState } from 'react'
import { supabase } from './lib/supabase'

export type AccountRole = 'user' | 'admin'
export type Account = {
  id?: string
  name: string
  email: string
  phone: string
  district: string
  city: string
  address?: string
  profileImageUrl?: string
  role: AccountRole
  isVerified?: boolean
  isSuspended?: boolean
  suspensionReason?: string | null
  aiAssistantEnabled?: boolean
  aiAutoReplyEnabled?: boolean
  aiReplyTimeoutSeconds?: number
}

const PREVIEW_STORAGE_KEY = 'pasu_preview_account'
const LEGACY_STORAGE_KEY = 'pasu_account'
const AUTH_EVENT = 'pasu_auth_changed'

function loadPreviewAccount(): Account | null {
  if (supabase || typeof window === 'undefined') return null
  try {
    const raw = localStorage.getItem(PREVIEW_STORAGE_KEY)
    if (!raw) return null
    const parsed = JSON.parse(raw) as Account
    if (parsed && typeof parsed.name === 'string' && typeof parsed.role === 'string') {
      return parsed
    }
  } catch {
    /* ignore parse errors */
  }
  return null
}

// Clear any stale legacy cache written by earlier builds when Supabase is active.
if (supabase && typeof window !== 'undefined') {
  try {
    localStorage.removeItem(LEGACY_STORAGE_KEY)
  } catch {
    /* ignore */
  }
}

let accountCache: Account | null = loadPreviewAccount()

function notifyAuthChange(account: Account | null) {
  accountCache = account
  if (typeof window !== 'undefined') {
    if (!supabase) {
      try {
        if (account) localStorage.setItem(PREVIEW_STORAGE_KEY, JSON.stringify(account))
        else localStorage.removeItem(PREVIEW_STORAGE_KEY)
      } catch {
        /* ignore */
      }
    }
    window.dispatchEvent(new CustomEvent(AUTH_EVENT, { detail: account }))
  }
}

export function getAccount(): Account | null {
  if (!accountCache && !supabase) {
    accountCache = loadPreviewAccount()
  }
  return accountCache
}

export function saveAccount(account: Account) {
  notifyAuthChange(account)
}

export function clearAccount() {
  notifyAuthChange(null)
}

export function isProfileComplete(account: Account | null) {
  return Boolean(
    account?.name.trim() &&
    account.email.trim() &&
    account.phone.trim() &&
    account.district.trim() &&
    account.city.trim(),
  )
}

export async function syncSupabaseAccount(userId: string): Promise<Account | null> {
  if (!supabase) return getAccount()
  const { data, error } = await supabase
    .from('profiles')
    .select(
      'id,full_name,phone_number,email,district,city,address,profile_image_url,role,is_verified,is_suspended,suspension_reason,ai_assistant_enabled,ai_auto_reply_enabled,ai_reply_timeout_seconds',
    )
    .eq('id', userId)
    .maybeSingle()
  if (error) throw error

  // A session can exist briefly before the sign-up trigger row lands.
  if (!data) {
    const { data: authUser } = await supabase.auth.getUser()
    const meta = (authUser.user?.user_metadata || {}) as Record<string, string | undefined>
    const fallback: Account = {
      id: userId,
      name: meta.full_name || authUser.user?.email?.split('@')[0] || 'Pasu User',
      phone: meta.phone_number || authUser.user?.phone || '',
      email: authUser.user?.email || '',
      district: meta.district || '',
      city: meta.city || '',
      role: 'user',
    }
    notifyAuthChange(fallback)
    return fallback
  }

  const account: Account = {
    id: data.id,
    name: data.full_name || data.email?.split('@')[0] || 'Pasu User',
    phone: data.phone_number || '',
    role: data.role === 'admin' ? 'admin' : 'user',
    email: data.email || '',
    district: data.district || '',
    city: data.city || '',
    address: data.address || '',
    profileImageUrl: data.profile_image_url || '',
    isVerified: Boolean(data.is_verified),
    isSuspended: Boolean(data.is_suspended),
    suspensionReason: data.suspension_reason || null,
    aiAssistantEnabled: Boolean(data.ai_assistant_enabled),
    aiAutoReplyEnabled: Boolean(data.ai_auto_reply_enabled),
    aiReplyTimeoutSeconds: data.ai_reply_timeout_seconds ?? 300,
  }
  notifyAuthChange(account)
  return account
}

export async function signOutAccount() {
  if (supabase) {
    const { error } = await supabase.auth.signOut()
    if (error) console.warn('Supabase sign out error:', error.message)
  }
  clearAccount()
}

export async function updateProfile(
  fields: Pick<Account, 'name' | 'email' | 'phone' | 'district' | 'city'> & {
    address?: string
    profileImageUrl?: string
  },
) {
  const current = getAccount()
  const next: Account = {
    ...current,
    ...fields,
    role: current?.role || 'user',
  }
  if (supabase) {
    const { data, error: authError } = await supabase.auth.getUser()
    if (authError || !data.user) throw authError || new Error('You must be signed in to update your profile.')
    const payload: Record<string, string | null> = {
      full_name: fields.name.trim(),
      email: fields.email.trim(),
      phone_number: fields.phone.trim(),
      district: fields.district.trim(),
      city: fields.city.trim(),
    }
    if (fields.address !== undefined) payload.address = fields.address.trim() || null
    if (fields.profileImageUrl !== undefined) payload.profile_image_url = fields.profileImageUrl || null

    const { error } = await supabase.from('profiles').update(payload).eq('id', data.user.id)
    if (error) throw error
    next.id = data.user.id
  }
  notifyAuthChange(next)
  return next
}

export async function uploadProfileAvatar(file: File): Promise<string> {
  if (!file.type.startsWith('image/')) throw new Error('Please choose a JPG, PNG, or WebP image.')
  if (file.size > 5 * 1024 * 1024) throw new Error('Profile photo must be smaller than 5 MB.')

  if (!supabase) {
    const dataUrl = await new Promise<string>((resolve, reject) => {
      const reader = new FileReader()
      reader.onload = () => resolve(String(reader.result || ''))
      reader.onerror = () => reject(new Error('Could not read the selected image.'))
      reader.readAsDataURL(file)
    })
    const current = getAccount()
    if (current) {
      await updateProfile({
        name: current.name,
        email: current.email,
        phone: current.phone,
        district: current.district,
        city: current.city,
        address: current.address,
        profileImageUrl: dataUrl,
      })
    }
    return dataUrl
  }

  const { data: authData, error: authError } = await supabase.auth.getUser()
  if (authError || !authData.user) throw authError || new Error('You must be signed in to change your photo.')

  const safeName = file.name.replace(/[^a-zA-Z0-9._-]/g, '_')
  const path = `${authData.user.id}/avatar-${Date.now()}-${safeName}`
  const upload = await supabase.storage.from('cattle-images').upload(path, file, {
    contentType: file.type,
    upsert: true,
  })
  if (upload.error) throw upload.error

  const { data: urlData } = supabase.storage.from('cattle-images').getPublicUrl(path)
  const { error: updateError } = await supabase
    .from('profiles')
    .update({ profile_image_url: urlData.publicUrl })
    .eq('id', authData.user.id)
  if (updateError) throw updateError

  await syncSupabaseAccount(authData.user.id)
  return urlData.publicUrl
}

export async function sendPasswordReset(email: string) {
  if (!supabase) throw new Error('Password recovery is unavailable until Supabase is configured.')
  const { error } = await supabase.auth.resetPasswordForEmail(email.trim(), {
    redirectTo: window.location.origin + '/reset-password',
  })
  if (error) throw error
}

export async function updatePassword(password: string) {
  if (!supabase) throw new Error('Password updates are unavailable until Supabase is configured.')
  if (password.length < 8) throw new Error('Use at least 8 characters for your new password.')
  const { error } = await supabase.auth.updateUser({ password })
  if (error) throw error
}

export function useAccountState(): { account: Account | null; loading: boolean } {
  const [account, setAccount] = useState<Account | null>(() => getAccount())
  const [loading, setLoading] = useState<boolean>(() => Boolean(supabase && !getAccount()))

  useEffect(() => {
    const handleAuthEvent = (event: Event) => {
      const customEvent = event as CustomEvent<Account | null>
      setAccount(customEvent.detail)
    }
    window.addEventListener(AUTH_EVENT, handleAuthEvent)

    if (!supabase) {
      return () => {
        window.removeEventListener(AUTH_EVENT, handleAuthEvent)
      }
    }

    let active = true
    supabase.auth
      .getSession()
      .then(async ({ data }) => {
        const user = data.session?.user
        if (!user) {
          if (active) {
            clearAccount()
            setAccount(null)
            setLoading(false)
          }
          return
        }
        try {
          const synced = await syncSupabaseAccount(user.id)
          if (active) setAccount(synced)
        } catch {
          if (active) setAccount(getAccount())
        } finally {
          if (active) setLoading(false)
        }
      })
      .catch(() => {
        if (active) setLoading(false)
      })

    const { data: subscription } = supabase.auth.onAuthStateChange((_event, session) => {
      if (!session?.user) {
        clearAccount()
        setAccount(null)
        setLoading(false)
        return
      }
      syncSupabaseAccount(session.user.id)
        .then(next => {
          if (active) {
            setAccount(next)
            setLoading(false)
          }
        })
        .catch(() => {
          if (active) setLoading(false)
        })
    })

    return () => {
      active = false
      window.removeEventListener(AUTH_EVENT, handleAuthEvent)
      subscription.subscription.unsubscribe()
    }
  }, [])

  return { account, loading }
}

export function useAccount(): Account | null {
  return useAccountState().account
}
