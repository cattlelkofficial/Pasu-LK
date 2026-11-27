import { useEffect, useState } from 'react'
import { Link } from 'react-router-dom'
import { FilePlus2, MessageCircle, ShieldCheck, Store } from 'lucide-react'
import { useAccount } from '@/auth'
import { formatLkr } from '@/data'
import { supabase } from '@/lib/supabase'
import { getAdminOverview } from '@/services/admin'
import { getDashboardSummary, type DashboardSummary } from '@/services/dashboard'
import { Alert, AlertDescription, AlertTitle } from '@/components/ui/alert'
import { Button } from '@/components/ui/button'
import { Card, CardContent, CardDescription, CardFooter, CardHeader, CardTitle } from '@/components/ui/card'
import {
  ActivityChart,
  OverviewSkeleton,
  StatCard,
} from '@/components/dashboard/DashboardPrimitives'
import { PageHeading } from '@/components/dashboard/DashboardShell'
import type { AdminTab } from '@/components/dashboard/adminTypes'

export function AdminOverview({
  embedded = false,
  refreshSignal = 0,
  onSelectTab,
  onOverviewLoaded,
}: {
  embedded?: boolean
  refreshSignal?: number
  onSelectTab?: (tab: AdminTab) => void
  onOverviewLoaded?: (data: Awaited<ReturnType<typeof getAdminOverview>>) => void
} = {}) {
  const [data, setData] = useState<Awaited<ReturnType<typeof getAdminOverview>> | null>(null)
  const [error, setError] = useState('')

  useEffect(() => {
    let active = true
    getAdminOverview()
      .then(result => {
        if (!active) return
        setData(result)
        setError('')
        onOverviewLoaded?.(result)
      })
      .catch(reason => {
        if (active) {
          setError(reason instanceof Error ? reason.message : 'Admin overview could not be loaded.')
        }
      })
    return () => {
      active = false
    }
  }, [refreshSignal, onOverviewLoaded])

  if (error && !data) {
    return (
      <Alert variant="destructive">
        <AlertTitle>Unable to load overview</AlertTitle>
        <AlertDescription>{error}</AlertDescription>
      </Alert>
    )
  }

  const statNav = (tab: AdminTab, path: string) =>
    onSelectTab ? { onClick: () => onSelectTab(tab) } : { path }

  return (
    <>
      {!embedded && (
        <PageHeading eyebrow="Owner overview" title="The marketplace at a glance." />
      )}
      {!data ? (
        <OverviewSkeleton />
      ) : (
        <>
          <div className="mb-5 grid grid-cols-2 gap-3.5 lg:grid-cols-4">
            <StatCard
              label="Registered users"
              value={String(data.users)}
              detail="All profiles"
              {...statNav('users', '/admin/users')}
            />
            <StatCard
              label="Active listings"
              value={String(data.active)}
              detail={`${data.listings} total listings`}
              {...statNav('listings', '/admin/listings')}
            />
            <StatCard
              label="Pending approvals"
              value={String(data.pending)}
              detail="Needs review"
              tone={data.pending > 0 ? 'lime' : ''}
              {...statNav('approvals', '/admin/approvals')}
            />
            <StatCard
              label="Seller verifications"
              value={String(data.pendingVerifications)}
              detail="Pending requests"
              tone={data.pendingVerifications > 0 ? 'lime' : ''}
              {...statNav('verifications', '/admin/verifications')}
            />
            <StatCard
              label="Sold cattle"
              value={String(data.sold)}
              detail="Marked sold"
              {...statNav('listings', '/admin/listings')}
            />
            <StatCard
              label="Transactions"
              value={String(data.transactions)}
              detail={`${data.completed} completed`}
              {...statNav('transactions', '/admin/transactions')}
            />
            <StatCard
              label="Commission revenue"
              value={formatLkr(data.revenue)}
              detail="Completed transactions"
              {...statNav('commission', '/admin/commission')}
            />
            <StatCard
              label="Open reports"
              value={String(data.reports)}
              detail="Moderation queue"
              tone={data.reports > 0 ? 'lime' : ''}
              {...statNav('reports', '/admin/reports')}
            />
          </div>
          <div className="grid gap-5 lg:grid-cols-[1.35fr_0.65fr]">
            <ActivityChart
              title="Marketplace records"
              labels={['Users', 'Listings', 'Active', 'Pending', 'Sold', 'Reports']}
              values={[data.users, data.listings, data.active, data.pending, data.sold, data.reports]}
              sourceLabel={supabase ? 'Supabase' : 'Preview'}
            />
            <Card className="flex flex-col justify-between border-border/70 shadow-xs">
              <CardHeader>
                <div className="mb-2 flex size-9 items-center justify-center rounded-lg bg-[#e9f0d7] text-[#214535]">
                  <ShieldCheck className="size-5" />
                </div>
                <CardTitle className="text-xl font-medium">Operational controls are live.</CardTitle>
                <CardDescription>
                  Review listings, verify sellers, moderate reports, and keep every decision logged
                  in the audit trail.
                </CardDescription>
              </CardHeader>
              <CardContent className="pt-0" />
              <CardFooter className="border-0 bg-transparent">
                {onSelectTab ? (
                  <Button className="w-full sm:w-auto" onClick={() => onSelectTab('approvals')}>
                    Review approvals
                  </Button>
                ) : (
                  <Button asChild className="w-full sm:w-auto">
                    <Link to="/admin/approvals">Review approvals</Link>
                  </Button>
                )}
              </CardFooter>
            </Card>
          </div>
        </>
      )}
    </>
  )
}

export function Overview() {
  const account = useAccount()!
  const isAdmin = account.role === 'admin'
  const [summary, setSummary] = useState<DashboardSummary | null>(null)
  const [loading, setLoading] = useState(!isAdmin)
  const [error, setError] = useState('')

  useEffect(() => {
    if (isAdmin) return
    let active = true
    getDashboardSummary()
      .then(result => {
        if (active) setSummary(result)
      })
      .catch(reason => {
        if (active) {
          setError(
            reason instanceof Error ? reason.message : 'Dashboard data could not be loaded.',
          )
        }
      })
      .finally(() => {
        if (active) setLoading(false)
      })
    return () => {
      active = false
    }
  }, [isAdmin])

  if (isAdmin) return <AdminOverview />

  const data = summary || {
    favourites: 0,
    listings: 0,
    pendingListings: 0,
    openEnquiries: 0,
    unreadMessages: 0,
    activeTransactions: 0,
    completedTransactions: 0,
    completedValue: 0,
  }

  return (
    <>
      <PageHeading
        eyebrow={`Welcome back, ${account.name.split(' ')[0]}`}
        title="Your marketplace, moving forward."
        action={
          <div className="flex flex-wrap gap-2.5">
            <Button variant="outline" asChild className="bg-card">
              <Link to="/dashboard/browse">
                <Store className="size-4" /> Browse cattle
              </Link>
            </Button>
            <Button asChild>
              <Link to="/dashboard/add-listing">
                <FilePlus2 className="size-4" /> Add new cattle
              </Link>
            </Button>
          </div>
        }
      />

      {loading ? (
        <OverviewSkeleton />
      ) : error ? (
        <Alert variant="destructive">
          <AlertTitle>Dashboard data could not be loaded</AlertTitle>
          <AlertDescription className="mt-2 flex flex-col items-start gap-3">
            <span>{error}</span>
            <Button variant="outline" size="sm" onClick={() => window.location.reload()}>
              Try again
            </Button>
          </AlertDescription>
        </Alert>
      ) : (
        <>
          <div className="mb-5 grid grid-cols-2 gap-3.5 lg:grid-cols-4">
            <StatCard
              label="Saved cattle"
              value={String(data.favourites)}
              detail="Your saved listings"
              tone="lime"
              path="/dashboard/saved"
            />
            <StatCard
              label="My listings"
              value={String(data.listings)}
              detail="All listings you own"
              path="/dashboard/listings"
            />
            <StatCard
              label="Pending approval"
              value={String(data.pendingListings)}
              detail="Waiting for review"
              path="/dashboard/listings"
            />
            <StatCard
              label="Open enquiries"
              value={String(data.openEnquiries)}
              detail="Sent and received"
              path="/dashboard/enquiries"
            />
            <StatCard
              label="Unread messages"
              value={String(data.unreadMessages)}
              detail="Private conversations"
              path="/dashboard/messages"
            />
            <StatCard
              label="Active transactions"
              value={String(data.activeTransactions)}
              detail="Needs attention"
              path="/dashboard/transactions"
            />
            <StatCard
              label="Completed transactions"
              value={String(data.completedTransactions)}
              detail="Successfully completed"
              path="/dashboard/transactions"
            />
            <StatCard
              label="Completed value"
              value={formatLkr(data.completedValue)}
              detail="Agreed prices only"
              path="/dashboard/transactions"
            />
          </div>
          <div className="grid gap-5 lg:grid-cols-[1.35fr_0.65fr]">
            <ActivityChart
              title="Your marketplace activity"
              labels={[
                'Saved',
                'Listings',
                'Pending',
                'Enquiries',
                'Messages',
                'Active deals',
                'Completed',
              ]}
              values={[
                data.favourites,
                data.listings,
                data.pendingListings,
                data.openEnquiries,
                data.unreadMessages,
                data.activeTransactions,
                data.completedTransactions,
              ]}
              sourceLabel={supabase ? 'Supabase' : 'Preview'}
            />
            <Card className="flex flex-col justify-between border-border/70 shadow-xs">
              <CardHeader>
                <div className="mb-2 flex size-9 items-center justify-center rounded-lg bg-[#e9f0d7] text-[#214535]">
                  <MessageCircle className="size-5" />
                </div>
                <CardTitle className="text-xl font-medium">Start buying or selling today.</CardTitle>
                <CardDescription>
                  Browse approved dairy cattle across Sri Lanka, shortlist favourites, or submit
                  your own listing for verification.
                </CardDescription>
              </CardHeader>
              <CardContent className="pt-0" />
              <CardFooter className="border-0 bg-transparent">
                <Button variant="outline" asChild className="w-full bg-card sm:w-auto">
                  <Link to="/dashboard/browse">Browse cattle</Link>
                </Button>
              </CardFooter>
            </Card>
          </div>
        </>
      )}
    </>
  )
}
