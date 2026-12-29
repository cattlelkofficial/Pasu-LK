import { createClient } from '@supabase/supabase-js'

declare const __PASU_SUPABASE_URL__: string | undefined
declare const __PASU_SUPABASE_ANON_KEY__: string | undefined

function isValidHttpUrl(value: string): boolean {
  try {
    const parsed = new URL(value)
    return (
      (parsed.protocol === 'https:' || parsed.protocol === 'http:') &&
      Boolean(parsed.host) &&
      !parsed.host.includes('your-project.supabase.co')
    )
  } catch {
    return false
  }
}

const supabaseUrl = (
  (typeof __PASU_SUPABASE_URL__ !== 'undefined' ? __PASU_SUPABASE_URL__ : '') ||
  import.meta.env.VITE_SUPABASE_URL ||
  ''
).trim()
const supabaseAnonKey = (
  (typeof __PASU_SUPABASE_ANON_KEY__ !== 'undefined' ? __PASU_SUPABASE_ANON_KEY__ : '') ||
  import.meta.env.VITE_SUPABASE_ANON_KEY ||
  ''
).trim()

const hasValidConfig =
  isValidHttpUrl(supabaseUrl) &&
  Boolean(supabaseAnonKey) &&
  !supabaseAnonKey.includes('your-publishable-anon-key')

export const supabase = hasValidConfig
  ? createClient(supabaseUrl, supabaseAnonKey, {
      auth: {
        persistSession: true,
        autoRefreshToken: true,
        detectSessionInUrl: true,
      },
    })
  : null
