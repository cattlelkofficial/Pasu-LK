import { useCallback, useEffect, useState } from 'react'
import { useLocation, useNavigate } from 'react-router-dom'
import { RefreshCw } from 'lucide-react'
import type { getAdminOverview } from '@/services/admin'
import {
  ADMIN_PRIMARY_TABS,
  ADMIN_TAB_META,
  type AdminTab,
} from '@/components/dashboard/adminTypes'
import { DashboardShell, PageHeading } from '@/components/dashboard/DashboardShell'
import { AdminOverview } from '@/components/dashboard/OverviewViews'
import { Approvals, Listings } from '@/components/dashboard/MarketplaceAndListingsViews'
import { Notifications, Transactions } from '@/components/dashboard/MessagesAndTransactionsViews'
import {
  AdminReports,
  Commission,
  Profile,
  Users,
  VerificationQueue,
} from '@/components/dashboard/AdminAndAccountViews'
import { Badge } from '@/components/ui/badge'
import { Button } from '@/components/ui/button'
import { Tabs, TabsList, TabsTrigger } from '@/components/ui/tabs'

export function AdminWorkspace({ initialTab = 'overview' }: { initialTab?: AdminTab }) {
  const location = useLocation()
  const navigate = useNavigate()
  const [activeTab, setActiveTab] = useState<AdminTab>(initialTab)
  const [visitedTabs, setVisitedTabs] = useState<AdminTab[]>(() =>
    initialTab === 'overview' ? ['overview'] : ['overview', initialTab],
  )
  const [listingQuery, setListingQuery] = useState('')
  const [refreshSignal, setRefreshSignal] = useState(0)
  const [badges, setBadges] = useState<Partial<Record<AdminTab, number>>>({})

  // Keep everything cleanly inside /admin rather than staying on legacy sub-URLs.
  useEffect(() => {
    if (location.pathname !== '/admin') {
      navigate('/admin', { replace: true })
    }
  }, [location.pathname, navigate])

  const selectTab = useCallback((tab: AdminTab, searchQuery?: string) => {
    setActiveTab(tab)
    setVisitedTabs(prev => (prev.includes(tab) ? prev : [...prev, tab]))
    if (searchQuery !== undefined) {
      setListingQuery(searchQuery)
    }
  }, [])

  const handleDataChanged = useCallback(() => {
    setRefreshSignal(n => n + 1)
  }, [])

  const handleOverviewLoaded = useCallback(
    (data: Awaited<ReturnType<typeof getAdminOverview>>) => {
      setBadges({
        approvals: data.pending,
        verifications: data.pendingVerifications,
        reports: data.reports,
      })
    },
    [],
  )

  const meta = ADMIN_TAB_META[activeTab]
  const hasVisited = (tab: AdminTab) => visitedTabs.includes(tab)

  return (
    <DashboardShell
      activeAdminTab={activeTab}
      onSelectAdminTab={selectTab}
      adminBadges={badges}
    >
      <PageHeading
        eyebrow={meta.eyebrow}
        title={meta.title}
        breadcrumbCurrent={meta.breadcrumb}
        onBreadcrumbRoot={() => selectTab('overview')}
        action={
          <div className="flex flex-wrap items-center gap-2">
            {activeTab !== 'overview' && (
              <Button
                type="button"
                variant="outline"
                size="sm"
                className="bg-card"
                onClick={() => selectTab('overview')}
              >
                Back to overview
              </Button>
            )}
            <Button
              type="button"
              variant="outline"
              size="sm"
              className="bg-card"
              onClick={handleDataChanged}
            >
              <RefreshCw className="size-3.5" /> Refresh
            </Button>
          </div>
        }
      />

      <div className="mb-6">
        <Tabs
          value={
            ADMIN_PRIMARY_TABS.some(item => item.tab === activeTab) ? activeTab : ''
          }
          onValueChange={val => {
            if (val) selectTab(val as AdminTab)
          }}
        >
          <TabsList className="flex !h-auto w-full flex-wrap justify-start gap-1 border border-border/70 bg-card p-1.5">
            {ADMIN_PRIMARY_TABS.map(item => {
              const Icon = item.icon
              const count = badges[item.tab]
              return (
                <TabsTrigger
                  key={item.tab}
                  value={item.tab}
                  className="flex-none gap-1.5 px-2.5 py-1.5 text-xs data-active:bg-[#214535] data-active:text-white data-active:hover:text-white"
                >
                  {Icon && <Icon className="size-3.5" />}
                  <span>{item.shortLabel}</span>
                  {typeof count === 'number' && count > 0 && (
                    <Badge className="ml-0.5 h-4 min-w-4 rounded-full bg-[#c8df71] px-1.5 text-[10px] font-bold text-[#17231d]">
                      {count}
                    </Badge>
                  )}
                </TabsTrigger>
              )
            })}
          </TabsList>
        </Tabs>
      </div>

      {/* Keep opened panels mounted so switching inside /admin stays instantaneous. */}
      <div className={activeTab === 'overview' ? 'block' : 'hidden'}>
        <AdminOverview
          embedded
          refreshSignal={refreshSignal}
          onSelectTab={tab => selectTab(tab)}
          onOverviewLoaded={handleOverviewLoaded}
        />
      </div>

      {hasVisited('approvals') && (
        <div className={activeTab === 'approvals' ? 'block' : 'hidden'}>
          <Approvals embedded refreshSignal={refreshSignal} onDataChanged={handleDataChanged} />
        </div>
      )}

      {hasVisited('verifications') && (
        <div className={activeTab === 'verifications' ? 'block' : 'hidden'}>
          <VerificationQueue
            embedded
            refreshSignal={refreshSignal}
            onDataChanged={handleDataChanged}
          />
        </div>
      )}

      {hasVisited('listings') && (
        <div className={activeTab === 'listings' ? 'block' : 'hidden'}>
          <Listings
            admin
            embedded
            query={listingQuery}
            onQueryChange={setListingQuery}
            refreshSignal={refreshSignal}
            onDataChanged={handleDataChanged}
          />
        </div>
      )}

      {hasVisited('users') && (
        <div className={activeTab === 'users' ? 'block' : 'hidden'}>
          <Users embedded refreshSignal={refreshSignal} onDataChanged={handleDataChanged} />
        </div>
      )}

      {hasVisited('reports') && (
        <div className={activeTab === 'reports' ? 'block' : 'hidden'}>
          <AdminReports
            embedded
            refreshSignal={refreshSignal}
            onDataChanged={handleDataChanged}
          />
        </div>
      )}

      {hasVisited('transactions') && (
        <div className={activeTab === 'transactions' ? 'block' : 'hidden'}>
          <Transactions embedded refreshSignal={refreshSignal} />
        </div>
      )}

      {hasVisited('commission') && (
        <div className={activeTab === 'commission' ? 'block' : 'hidden'}>
          <Commission embedded refreshSignal={refreshSignal} />
        </div>
      )}

      {hasVisited('notifications') && (
        <div className={activeTab === 'notifications' ? 'block' : 'hidden'}>
          <Notifications embedded refreshSignal={refreshSignal} />
        </div>
      )}

      {hasVisited('profile') && (
        <div className={activeTab === 'profile' ? 'block' : 'hidden'}>
          <Profile embedded />
        </div>
      )}
    </DashboardShell>
  )
}
