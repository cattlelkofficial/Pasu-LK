import { Suspense, lazy, type ReactNode } from 'react'
import { Navigate, useLocation } from 'react-router-dom'
import { useAccountState } from './auth'
import { DashboardShell } from './components/dashboard/DashboardShell'
import { OverviewSkeleton } from './components/dashboard/DashboardPrimitives'
import { Overview } from './components/dashboard/OverviewViews'
import { AddOrEditListing } from './components/dashboard/ListingFormView'
import {
  BrowseDashboard,
  Listings,
  SavedDashboard,
} from './components/dashboard/MarketplaceAndListingsViews'
import {
  Enquiries,
  EnquiriesList,
  Notifications,
  Transactions,
} from './components/dashboard/MessagesAndTransactionsViews'
import { MyVerification, Profile } from './components/dashboard/AdminAndAccountViews'
import { resolveAdminTabFromPath } from './components/dashboard/adminTypes'

const AdminWorkspace = lazy(() =>
  import('./components/dashboard/AdminWorkspace').then(module => ({
    default: module.AdminWorkspace,
  })),
)

export function Dashboard() {
  const path = useLocation().pathname
  const { account, loading: authLoading } = useAccountState()

  if (authLoading) {
    return (
      <div className="mx-auto max-w-[1250px] px-6 py-12">
        <OverviewSkeleton />
      </div>
    )
  }
  if (!account) return <Navigate to="/login" replace state={{ from: path }} />

  const admin = account.role === 'admin'
  const adminPath = path.startsWith('/admin')
  if (adminPath && !admin) return <Navigate to="/dashboard" replace />
  if (!adminPath && admin) return <Navigate to="/admin" replace />

  if (admin) {
    return (
      <Suspense
        fallback={
          <div className="mx-auto max-w-[1250px] px-6 py-12">
            <OverviewSkeleton />
          </div>
        }
      >
        <AdminWorkspace initialTab={resolveAdminTabFromPath(path)} />
      </Suspense>
    )
  }

  const editListingId = path.match(/\/dashboard\/edit-listing\/([^/]+)/)?.[1]
  let content: ReactNode = <Overview />
  if (path.includes('add-listing')) content = <AddOrEditListing />
  else if (editListingId) content = <AddOrEditListing editId={editListingId} />
  else if (path.includes('verification')) content = <MyVerification />
  else if (path.includes('listings')) content = <Listings />
  else if (path.includes('browse')) content = <BrowseDashboard />
  else if (path.includes('saved')) content = <SavedDashboard />
  else if (path.includes('enquiries')) content = <EnquiriesList />
  else if (path.includes('messages')) content = <Enquiries />
  else if (path.includes('transactions')) content = <Transactions />
  else if (path.includes('notifications')) content = <Notifications />
  else if (path.includes('profile')) content = <Profile />

  return <DashboardShell>{content}</DashboardShell>
}
