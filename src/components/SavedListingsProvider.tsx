import { useCallback, useEffect, useState } from 'react'
import type { ReactNode } from 'react'
import { useLocation, useNavigate } from 'react-router-dom'
import { useAccount } from '../auth'
import { supabase } from '../lib/supabase'
import { notify } from '../lib/notify'
import { getSavedListingIds, toggleFavourite } from '../services/marketplace'
import { SavedListingsContext } from '../hooks/useSavedListings'
import { useListingsSync } from '../hooks/useListingsSync'

export function SavedListingsProvider({ children }: { children: ReactNode }) {
  const account = useAccount()
  const navigate = useNavigate()
  const location = useLocation()
  const [savedIds, setSavedIds] = useState<Set<string>>(() => new Set())

  const refreshSaved = useCallback(async () => {
    try {
      const ids = await getSavedListingIds()
      setSavedIds(new Set(ids))
    } catch {
      setSavedIds(new Set())
    }
  }, [])

  useEffect(() => {
    let active = true
    getSavedListingIds()
      .then(ids => {
        if (active) setSavedIds(new Set(ids))
      })
      .catch(() => {
        if (active) setSavedIds(new Set())
      })
    return () => {
      active = false
    }
  }, [account?.id, account?.email])

  useListingsSync(refreshSaved, 'favourites')

  const isSaved = useCallback((listingId: string) => savedIds.has(listingId), [savedIds])

  const toggleSaved = useCallback(
    async (cow: { id: string; title: string }) => {
      if (supabase && !account) {
        notify('Sign in to save cattle', 'Log in to keep a shortlist across sessions.', 'info')
        navigate('/login', { state: { from: location.pathname + location.search } })
        return false
      }

      const previouslySaved = savedIds.has(cow.id)
      setSavedIds(prev => {
        const next = new Set(prev)
        if (previouslySaved) next.delete(cow.id)
        else next.add(cow.id)
        return next
      })

      try {
        await toggleFavourite(cow.id, previouslySaved)
        notify(
          previouslySaved ? 'Removed from saved' : 'Saved to your shortlist',
          cow.title,
          'success',
        )
        return !previouslySaved
      } catch (error) {
        setSavedIds(prev => {
          const reverted = new Set(prev)
          if (previouslySaved) reverted.add(cow.id)
          else reverted.delete(cow.id)
          return reverted
        })
        const message =
          error instanceof Error ? error.message : 'Unable to update saved listings.'
        notify('Could not update saved cattle', message, 'destructive')
        return previouslySaved
      }
    },
    [account, location.pathname, location.search, navigate, savedIds],
  )

  return (
    <SavedListingsContext.Provider value={{ savedIds, isSaved, toggleSaved, refreshSaved }}>
      {children}
    </SavedListingsContext.Provider>
  )
}
