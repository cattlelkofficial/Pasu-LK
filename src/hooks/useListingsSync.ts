import { useEffect, useRef } from 'react'
import { supabase } from '@/lib/supabase'

const POLL_INTERVAL_MS = 30_000
const DEBOUNCE_MS = 120

/**
 * Triggers [onSync] when the browser tab regains focus, receives a Realtime
 * `cow_listings` event, or refreshes in the foreground so web and mobile listings
 * remain aligned.
 */
export function useListingsSync(onSync: () => void, extraTable?: string) {
  const onSyncRef = useRef(onSync)
  useEffect(() => {
    onSyncRef.current = onSync
  }, [onSync])

  useEffect(() => {
    let timer: ReturnType<typeof setTimeout> | null = null
    const schedule = () => {
      if (timer) clearTimeout(timer)
      timer = setTimeout(() => {
        onSyncRef.current()
      }, DEBOUNCE_MS)
    }

    const onVisibility = () => {
      if (document.visibilityState === 'visible') schedule()
    }

    window.addEventListener('focus', schedule)
    document.addEventListener('visibilitychange', onVisibility)

    const pollId = window.setInterval(() => {
      if (document.visibilityState === 'visible') schedule()
    }, POLL_INTERVAL_MS)

    const channel = supabase
      ? (() => {
          const next = supabase
            .channel(`pasu-listings-sync-${Math.random().toString(36).slice(2, 8)}`)
            .on(
              'postgres_changes',
              { event: '*', schema: 'public', table: 'cow_listings' },
              schedule,
            )
          if (extraTable) {
            next.on(
              'postgres_changes',
              { event: '*', schema: 'public', table: extraTable },
              schedule,
            )
          }
          return next.subscribe()
        })()
      : null

    return () => {
      if (timer) clearTimeout(timer)
      window.clearInterval(pollId)
      window.removeEventListener('focus', schedule)
      document.removeEventListener('visibilitychange', onVisibility)
      if (channel && supabase) {
        void supabase.removeChannel(channel)
      }
    }
  }, [extraTable])
}
