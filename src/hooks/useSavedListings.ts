import { createContext, useContext } from 'react'

export type SavedListingsContextValue = {
  savedIds: Set<string>
  isSaved: (listingId: string) => boolean
  toggleSaved: (cow: { id: string; title: string }) => Promise<boolean>
  refreshSaved: () => Promise<void>
}

export const SavedListingsContext = createContext<SavedListingsContextValue | null>(null)

export function useSavedListings() {
  const ctx = useContext(SavedListingsContext)
  if (!ctx) {
    throw new Error('useSavedListings must be used within SavedListingsProvider')
  }
  return ctx
}
