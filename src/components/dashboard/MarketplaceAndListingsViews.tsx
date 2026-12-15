import { useEffect, useState } from 'react'
import { Link, useSearchParams } from 'react-router-dom'
import {
  ArrowUpRight,
  Bookmark,
  Check,
  ClipboardCheck,
  EyeOff,
  FilePlus2,
  Leaf,
  MapPin,
  Pencil,
  Search,
  ShieldCheck,
  Store,
  Trash2,
} from 'lucide-react'
import {
  commonBreeds,
  districts,
  formatAge,
  formatLkr,
  type Cattle,
} from '@/data'
import { useListingsSync } from '@/hooks/useListingsSync'
import { useSavedListings } from '@/hooks/useSavedListings'
import { notify } from '@/lib/notify'
import { formatUserError } from '@/lib/utils'
import {
  deleteAdminListing,
  getAdminListings,
  reviewListing,
  type AdminListing,
} from '@/services/admin'
import { searchApprovedCattle } from '@/services/cattle'
import { getMyListings, getSavedListings, type ListingRow } from '@/services/dashboard'
import { removeOwnListing, updateOwnListingStatus } from '@/services/marketplace'
import { ReasonDialog } from '@/components/ReasonDialog'
import {
  DashboardEmpty,
  RowsSkeleton,
  StatusBadge,
} from '@/components/dashboard/DashboardPrimitives'
import { PageHeading } from '@/components/dashboard/DashboardShell'
import { Alert, AlertDescription, AlertTitle } from '@/components/ui/alert'
import {
  AlertDialog,
  AlertDialogAction,
  AlertDialogCancel,
  AlertDialogContent,
  AlertDialogDescription,
  AlertDialogFooter,
  AlertDialogHeader,
  AlertDialogTitle,
} from '@/components/ui/alert-dialog'
import { Button } from '@/components/ui/button'
import { Card, CardContent } from '@/components/ui/card'
import { Input } from '@/components/ui/input'
import { ScrollArea, ScrollBar } from '@/components/ui/scroll-area'
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select'
import { Skeleton } from '@/components/ui/skeleton'
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from '@/components/ui/table'
import { Tabs, TabsList, TabsTrigger } from '@/components/ui/tabs'

const LISTING_STATUS_TABS = [
  ['all', 'All'],
  ['approved', 'Approved'],
  ['pending', 'Pending'],
  ['draft', 'Draft'],
  ['inactive', 'Hidden'],
  ['rejected', 'Rejected'],
  ['sold', 'Sold'],
] as const

export function Listings({
  admin = false,
  embedded = false,
  query: controlledQuery,
  onQueryChange,
  refreshSignal = 0,
  onDataChanged,
}: {
  admin?: boolean
  embedded?: boolean
  query?: string
  onQueryChange?: (next: string) => void
  refreshSignal?: number
  onDataChanged?: () => void
}) {
  const [searchParams] = useSearchParams()
  const [localFilter, setLocalFilter] = useState(() => searchParams.get('q') || '')
  const filter = controlledQuery !== undefined ? controlledQuery : localFilter
  const setFilter = (next: string) => {
    if (onQueryChange) onQueryChange(next)
    else setLocalFilter(next)
  }
  const [statusFilter, setStatusFilter] = useState('')
  const [rows, setRows] = useState<(ListingRow | AdminListing)[] | null>(null)
  const [error, setError] = useState('')
  const [busyId, setBusyId] = useState('')
  const [rejectingId, setRejectingId] = useState<string | null>(null)
  const [deletingRow, setDeletingRow] = useState<(ListingRow | AdminListing) | null>(null)
  const [syncTick, setSyncTick] = useState(0)

  useListingsSync(() => setSyncTick(tick => tick + 1))

  useEffect(() => {
    let active = true
    ;(admin ? getAdminListings(statusFilter) : getMyListings())
      .then(result => {
        if (!active) return
        setRows(result)
        setError('')
      })
      .catch(reason => {
        if (active) {
          setError(formatUserError(reason, 'Listings could not be loaded.'))
        }
      })
    return () => {
      active = false
    }
  }, [admin, statusFilter, refreshSignal, syncTick])

  const visible = (rows || []).filter(row => {
    const matchesStatus = !statusFilter || row.listing_status === statusFilter
    const matchesQuery =
      !filter.trim() ||
      `${row.title} ${row.breed} ${row.district} ${row.city}`
        .toLowerCase()
        .includes(filter.trim().toLowerCase())
    return matchesStatus && matchesQuery
  })

  const handleSellerStatus = async (
    id: string,
    nextStatus: 'draft' | 'pending' | 'inactive',
    label: string,
  ) => {
    setBusyId(id)
    try {
      await updateOwnListingStatus(id, nextStatus)
      setRows(prev =>
        (prev || []).map(row =>
          row.id === id
            ? {
                ...row,
                listing_status: nextStatus,
                rejection_reason: nextStatus === 'pending' ? null : row.rejection_reason,
              }
            : row,
        ),
      )
      notify('Listing updated', label, 'success')
      onDataChanged?.()
    } catch (issue) {
      notify(
        'Update failed',
        formatUserError(issue, 'Listing status could not be changed.'),
        'destructive',
      )
    } finally {
      setBusyId('')
    }
  }

  const handleAdminReview = async (
    id: string,
    decision: 'approved' | 'rejected',
    reason?: string,
  ) => {
    setBusyId(id)
    try {
      await reviewListing(id, decision, reason)
      setRows(prev =>
        (prev || []).map(row =>
          row.id === id
            ? { ...row, listing_status: decision, rejection_reason: reason || null }
            : row,
        ),
      )
      notify(
        decision === 'approved' ? 'Listing approved' : 'Listing rejected',
        decision === 'approved' ? 'Live in the public marketplace.' : reason,
        decision === 'approved' ? 'success' : 'default',
      )
      onDataChanged?.()
    } catch (issue) {
      notify(
        'Decision not saved',
        formatUserError(issue, 'Unable to review listing.'),
        'destructive',
      )
    } finally {
      setBusyId('')
    }
  }

  const handleDelete = async () => {
    if (!deletingRow) return
    const target = deletingRow
    setBusyId(target.id)
    try {
      if (admin) {
        await deleteAdminListing(target.id)
        setRows(prev => (prev || []).filter(row => row.id !== target.id))
        notify('Listing deleted', target.title, 'default')
      } else {
        const outcome = await removeOwnListing(target.id)
        if (outcome === 'deleted') {
          setRows(prev => (prev || []).filter(row => row.id !== target.id))
          notify('Listing removed', target.title, 'default')
        } else {
          setRows(prev =>
            (prev || []).map(row =>
              row.id === target.id ? { ...row, listing_status: 'inactive' } : row,
            ),
          )
          notify(
            'Listing hidden',
            'Because buyer activity or orders reference this listing, it has been hidden instead.',
            'default',
          )
        }
      }
      setDeletingRow(null)
      onDataChanged?.()
    } catch (issue) {
      notify(
        admin ? 'Delete failed' : 'Removal failed',
        formatUserError(
          issue,
          admin ? 'Listing could not be deleted.' : 'Listing could not be removed.',
        ),
        'destructive',
      )
    } finally {
      setBusyId('')
    }
  }

  return (
    <>
      {!embedded && (
        <PageHeading
          eyebrow={admin ? 'Marketplace management' : 'Your cattle'}
          title={admin ? 'Keep every listing clear.' : 'Listings that tell the story.'}
          action={
            !admin && (
              <Button asChild>
                <Link to="/dashboard/add-listing">
                  <FilePlus2 className="size-4" /> Add new cattle
                </Link>
              </Button>
            )
          }
        />
      )}

      <ReasonDialog
        open={Boolean(rejectingId)}
        title="Reject this listing?"
        description="The seller sees your feedback and can revise and resubmit the listing."
        confirmLabel="Reject listing"
        busy={Boolean(busyId)}
        onCancel={() => setRejectingId(null)}
        onConfirm={reason => {
          const id = rejectingId
          setRejectingId(null)
          if (id) void handleAdminReview(id, 'rejected', reason)
        }}
      />

      <AlertDialog
        open={Boolean(deletingRow)}
        onOpenChange={open => {
          if (!open) setDeletingRow(null)
        }}
      >
        <AlertDialogContent>
          <AlertDialogHeader>
            <AlertDialogTitle>
              {admin ? `Delete ${deletingRow?.title}?` : `Remove ${deletingRow?.title}?`}
            </AlertDialogTitle>
            <AlertDialogDescription>
              {admin
                ? 'This permanently removes the listing from the marketplace. This action cannot be undone.'
                : 'Permanently remove this listing and its photos. If buyer conversations or order records exist, the listing will be hidden instead.'}
            </AlertDialogDescription>
          </AlertDialogHeader>
          <AlertDialogFooter>
            <AlertDialogCancel disabled={Boolean(busyId)}>Cancel</AlertDialogCancel>
            <AlertDialogAction
              variant="destructive"
              disabled={Boolean(busyId)}
              onClick={event => {
                event.preventDefault()
                void handleDelete()
              }}
            >
              {busyId ? (admin ? 'Deleting…' : 'Removing…') : admin ? 'Delete listing' : 'Remove listing'}
            </AlertDialogAction>
          </AlertDialogFooter>
        </AlertDialogContent>
      </AlertDialog>

      <div className="mb-4 flex flex-wrap items-center justify-between gap-3">
        <div className="relative w-full sm:w-80">
          <Search className="pointer-events-none absolute top-1/2 left-3 size-4 -translate-y-1/2 text-muted-foreground" />
          <Input
            placeholder="Search listings"
            value={filter}
            onChange={event => setFilter(event.target.value)}
            className="bg-card pl-9"
          />
        </div>
        <Tabs
          value={statusFilter || 'all'}
          onValueChange={val => setStatusFilter(val === 'all' ? '' : val)}
        >
          <TabsList className="h-auto flex-wrap bg-card p-1 border border-border/70">
            {LISTING_STATUS_TABS.map(([value, label]) => (
              <TabsTrigger key={value} value={value} className="px-3 py-1.5 text-xs">
                {label}
              </TabsTrigger>
            ))}
          </TabsList>
        </Tabs>
      </div>

      {error && (
        <Alert variant="destructive" className="mb-4">
          <AlertDescription>{error}</AlertDescription>
        </Alert>
      )}

      <Card className="overflow-hidden border-border/70 py-0 shadow-xs">
        {rows === null ? (
          <RowsSkeleton count={5} />
        ) : visible.length ? (
          <ScrollArea className="w-full">
            <Table className="min-w-[740px]">
              <TableHeader className="bg-[#faf9f5]">
                <TableRow className="hover:bg-[#faf9f5]">
                  <TableHead className="px-4 text-[10px] tracking-[0.08em] text-muted-foreground uppercase">
                    Listing
                  </TableHead>
                  <TableHead className="px-4 text-[10px] tracking-[0.08em] text-muted-foreground uppercase">
                    Location
                  </TableHead>
                  <TableHead className="px-4 text-[10px] tracking-[0.08em] text-muted-foreground uppercase">
                    Price
                  </TableHead>
                  <TableHead className="px-4 text-[10px] tracking-[0.08em] text-muted-foreground uppercase">
                    Status
                  </TableHead>
                  <TableHead className="px-4 text-[10px] tracking-[0.08em] text-muted-foreground uppercase">
                    Updated
                  </TableHead>
                  <TableHead className="px-4 text-[10px] tracking-[0.08em] text-muted-foreground uppercase">
                    Actions
                  </TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {visible.map(row => {
                  const image = [...(row.cow_images || [])].sort(
                    (a, b) => Number(b.is_primary) - Number(a.is_primary),
                  )[0]?.image_url
                  const editable = ['draft', 'pending', 'rejected', 'inactive'].includes(
                    row.listing_status,
                  )
                  return (
                    <TableRow key={row.id}>
                      <TableCell className="px-4 py-3.5">
                        <div className="flex items-center gap-3">
                          {image ? (
                            <img
                              src={image}
                              alt=""
                              className="size-10 shrink-0 rounded-md object-cover"
                            />
                          ) : (
                            <span className="grid size-10 shrink-0 place-items-center rounded-md bg-secondary text-muted-foreground">
                              <Leaf className="size-4" />
                            </span>
                          )}
                          <div className="min-w-0">
                            <div className="font-semibold text-foreground">{row.title}</div>
                            <div className="text-[11px] text-muted-foreground">
                              {row.breed} · {row.daily_yield_liters}L daily
                            </div>
                          </div>
                        </div>
                      </TableCell>
                      <TableCell className="px-4 text-xs">
                        {row.district}, {row.city}
                      </TableCell>
                      <TableCell className="px-4 text-xs font-medium tabular-nums">
                        {formatLkr(row.asking_price_lkr)}
                      </TableCell>
                      <TableCell className="px-4">
                        <StatusBadge status={row.listing_status} />
                        {row.rejection_reason && (
                          <div className="mt-1 max-w-[220px] truncate text-[11px] text-muted-foreground">
                            {row.rejection_reason}
                          </div>
                        )}
                      </TableCell>
                      <TableCell className="px-4 text-xs text-muted-foreground tabular-nums">
                        {new Date(row.updated_at || row.created_at).toLocaleDateString('en-LK')}
                      </TableCell>
                      <TableCell className="px-4">
                        <div className="flex items-center gap-1.5">
                          <Button variant="ghost" size="icon-sm" asChild title="View listing">
                            <Link to={`/cattle/${row.id}`} aria-label={`View ${row.title}`}>
                              <ArrowUpRight className="size-4" />
                            </Link>
                          </Button>
                          {!admin && editable && (
                            <Button variant="ghost" size="icon-sm" asChild title="Edit listing">
                              <Link
                                to={`/dashboard/edit-listing/${row.id}`}
                                aria-label={`Edit ${row.title}`}
                              >
                                <Pencil className="size-3.5" />
                              </Link>
                            </Button>
                          )}
                          {!admin && ['draft', 'rejected', 'inactive'].includes(row.listing_status) && (
                            <Button
                              variant="outline"
                              size="xs"
                              disabled={busyId === row.id}
                              onClick={() =>
                                handleSellerStatus(
                                  row.id,
                                  'pending',
                                  'Submitted for administrator review.',
                                )
                              }
                            >
                              Submit
                            </Button>
                          )}
                          {!admin && ['pending', 'inactive'].includes(row.listing_status) && (
                            <Button
                              variant="outline"
                              size="xs"
                              disabled={busyId === row.id}
                              onClick={() =>
                                handleSellerStatus(row.id, 'draft', 'Moved back to drafts.')
                              }
                            >
                              To draft
                            </Button>
                          )}
                          {!admin && row.listing_status === 'approved' && (
                            <Button
                              variant="outline"
                              size="xs"
                              disabled={busyId === row.id}
                              onClick={() =>
                                handleSellerStatus(
                                  row.id,
                                  'inactive',
                                  'Listing hidden from the marketplace.',
                                )
                              }
                            >
                              <EyeOff className="size-3.5" />
                              Hide
                            </Button>
                          )}
                          {admin && row.listing_status === 'pending' && (
                            <>
                              <Button
                                size="xs"
                                disabled={busyId === row.id}
                                onClick={() => void handleAdminReview(row.id, 'approved')}
                              >
                                Approve
                              </Button>
                              <Button
                                variant="outline"
                                size="xs"
                                disabled={busyId === row.id}
                                onClick={() => setRejectingId(row.id)}
                              >
                                Reject
                              </Button>
                            </>
                          )}
                          {row.listing_status !== 'sold' && (
                            <Button
                              variant="ghost"
                              size="icon-sm"
                              aria-label={`${admin ? 'Delete' : 'Remove'} ${row.title}`}
                              title={admin ? 'Delete listing' : 'Remove listing'}
                              className="text-muted-foreground hover:text-destructive"
                              onClick={() => setDeletingRow(row)}
                            >
                              <Trash2 className="size-4" />
                            </Button>
                          )}
                        </div>
                      </TableCell>
                    </TableRow>
                  )
                })}
              </TableBody>
            </Table>
            <ScrollBar orientation="horizontal" />
          </ScrollArea>
        ) : (
          <DashboardEmpty
            icon={Store}
            className="border-0"
            title={error ? 'Listings unavailable' : 'No listings found'}
            description={
              statusFilter || filter
                ? 'Try clearing your search or switching status filter.'
                : admin
                  ? 'Listings submitted by sellers will appear here.'
                  : 'Create your first cattle listing to see it here.'
            }
            action={
              !error && !admin ? (
                <Button asChild>
                  <Link to="/dashboard/add-listing">Add new cattle</Link>
                </Button>
              ) : undefined
            }
          />
        )}
      </Card>
    </>
  )
}

export function Approvals({
  embedded = false,
  refreshSignal = 0,
  onDataChanged,
}: {
  embedded?: boolean
  refreshSignal?: number
  onDataChanged?: () => void
} = {}) {
  const [rows, setRows] = useState<AdminListing[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [busy, setBusy] = useState('')
  const [rejecting, setRejecting] = useState<string | null>(null)
  const [syncTick, setSyncTick] = useState(0)

  useListingsSync(() => setSyncTick(tick => tick + 1))

  useEffect(() => {
    let active = true
    getAdminListings('pending')
      .then(data => {
        if (active) setRows(data)
      })
      .catch(reason => {
        if (active) {
          setError(formatUserError(reason, 'Approval queue could not be loaded.'))
        }
      })
      .finally(() => {
        if (active) setLoading(false)
      })
    return () => {
      active = false
    }
  }, [refreshSignal, syncTick])

  const decide = async (id: string, decision: 'approved' | 'rejected', reason?: string) => {
    setBusy(id)
    try {
      await reviewListing(id, decision, reason)
      setRows(previous => previous.filter(row => row.id !== id))
      notify(
        decision === 'approved' ? 'Listing approved' : 'Listing rejected',
        decision === 'approved' ? 'It is live in the marketplace now.' : reason,
        decision === 'approved' ? 'success' : 'default',
      )
      onDataChanged?.()
    } catch (issue) {
      const message = formatUserError(issue, 'Listing decision could not be saved.')
      setError(message)
      notify('Decision not saved', message, 'destructive')
    } finally {
      setBusy('')
    }
  }

  return (
    <>
      {!embedded && <PageHeading eyebrow="Verification queue" title="Review with confidence." />}
      <ReasonDialog
        open={Boolean(rejecting)}
        title="Reject this listing?"
        description="The seller keeps the listing and sees your reason, so it needs to be specific."
        confirmLabel="Reject listing"
        busy={Boolean(busy)}
        onCancel={() => setRejecting(null)}
        onConfirm={reason => {
          const id = rejecting
          setRejecting(null)
          if (id) void decide(id, 'rejected', reason)
        }}
      />
      <Alert className="mb-6 border-l-4 border-l-[#27634A] bg-[#E7EFEA]">
        <ClipboardCheck className="size-4 text-[#173F32]" />
        <AlertTitle>{rows.length} listings need your review</AlertTitle>
        <AlertDescription className="text-[#718078]">
          Decisions are stored with administrator identity, timestamp, and reason.
        </AlertDescription>
      </Alert>
      {error && (
        <Alert variant="destructive" className="mb-4">
          <AlertDescription>{error}</AlertDescription>
        </Alert>
      )}
      {loading ? (
        <div className="grid gap-4 md:grid-cols-2">
          {[0, 1].map(i => (
            <Card key={i} className="flex flex-row gap-4 p-4">
              <Skeleton className="h-40 w-36 shrink-0 rounded-lg" />
              <div className="flex-1 space-y-3 py-1">
                <Skeleton className="h-5 w-24" />
                <Skeleton className="h-6 w-48" />
                <Skeleton className="h-4 w-full" />
              </div>
            </Card>
          ))}
        </div>
      ) : rows.length ? (
        <div className="grid gap-4 md:grid-cols-2">
          {rows.map(row => {
            const image = [...(row.cow_images || [])].sort(
              (a, b) => Number(b.is_primary) - Number(a.is_primary),
            )[0]?.image_url
            return (
              <Card key={row.id} className="overflow-hidden border-border/70 py-0 shadow-xs sm:flex-row">
                {image ? (
                  <img
                    src={image}
                    alt={row.title}
                    className="h-48 w-full shrink-0 object-cover sm:h-auto sm:w-36"
                  />
                ) : (
                  <div className="flex h-44 w-full shrink-0 flex-col items-center justify-center gap-1.5 bg-secondary text-muted-foreground sm:h-auto sm:w-36">
                    <Leaf className="size-6" />
                    <small className="text-[11px]">No photo</small>
                  </div>
                )}
                <CardContent className="flex flex-1 flex-col justify-between gap-3 p-4">
                  <div className="space-y-2">
                    <div className="flex flex-wrap items-center justify-between gap-2">
                      <StatusBadge status="pending" label="Pending review" />
                      <span className="text-[10px] font-bold tracking-[0.09em] text-[#27634A] uppercase">
                        {row.district} · {row.city}
                      </span>
                    </div>
                    <h3 className="text-lg font-medium text-foreground">{row.title}</h3>
                    <p className="text-xs text-muted-foreground">
                      {row.breed} · {row.daily_yield_liters}L daily ·{' '}
                      {formatLkr(row.asking_price_lkr)}
                    </p>
                    {row.description && (
                      <p className="line-clamp-2 text-xs text-muted-foreground">{row.description}</p>
                    )}
                    <small className="block text-[11px] text-muted-foreground">
                      {row.profiles?.full_name || 'Pasu seller'}
                    </small>
                  </div>
                  <div className="flex flex-wrap gap-2 pt-2">
                    <Button
                      size="sm"
                      disabled={busy === row.id}
                      onClick={() => void decide(row.id, 'approved')}
                    >
                      {busy === row.id ? 'Saving...' : 'Approve listing'}
                    </Button>
                    <Button
                      variant="outline"
                      size="sm"
                      disabled={busy === row.id}
                      onClick={() => setRejecting(row.id)}
                    >
                      Reject
                    </Button>
                    <Button variant="ghost" size="sm" asChild>
                      <Link to={`/cattle/${row.id}`}>Inspect</Link>
                    </Button>
                  </div>
                </CardContent>
              </Card>
            )
          })}
        </div>
      ) : (
        <DashboardEmpty
          icon={Check}
          title="Approval queue is clear"
          description="New pending listings will appear here."
        />
      )}
    </>
  )
}

export function DashboardCattleCard({
  cow,
  onUnsave,
}: {
  cow: Cattle
  onUnsave?: (listingId: string) => void
}) {
  const { isSaved, toggleSaved } = useSavedListings()
  const saved = isSaved(cow.id)

  return (
    <Card className="group relative overflow-hidden border-border/70 py-0 shadow-xs transition-all duration-200 hover:-translate-y-0.5 hover:shadow-md">
      <Link to={`/cattle/${cow.id}`} className="block h-44 overflow-hidden bg-secondary">
        {cow.image ? (
          <img
            src={cow.image}
            alt={cow.title}
            className="size-full object-cover transition-transform duration-300 group-hover:scale-105"
          />
        ) : (
          <span className="flex size-full flex-col items-center justify-center gap-1.5 text-muted-foreground">
            <Leaf className="size-5" />
            <small className="text-[11px]">No photo yet</small>
          </span>
        )}
      </Link>
      <Button
        type="button"
        variant="secondary"
        size="icon-sm"
        className={`absolute top-2.5 right-2.5 rounded-full bg-white/95 shadow-sm hover:bg-white ${
          saved ? 'text-[#173F32]' : 'text-[#202923]'
        }`}
        onClick={async () => {
          const nextSaved = await toggleSaved(cow)
          if (!nextSaved && onUnsave) onUnsave(cow.id)
        }}
        aria-label={saved ? 'Remove bookmark' : 'Save listing'}
      >
        <Bookmark className="size-4" fill={saved ? 'currentColor' : 'none'} />
      </Button>
      <CardContent className="space-y-1.5 p-4">
        <span className="inline-flex items-center gap-1 text-[11px] font-bold text-[#27634A]">
          <MapPin className="size-3" /> {cow.city}, {cow.district}
        </span>
        <h3 className="text-base font-semibold tracking-tight text-foreground">
          <Link to={`/cattle/${cow.id}`} className="hover:underline">
            {cow.title}
          </Link>
        </h3>
        <p className="text-xs text-muted-foreground">
          {cow.breed} · {cow.dailyYield}L daily · {formatAge(cow.age, cow.ageMonths)}
        </p>
        <strong className="block pt-1 text-sm font-bold tabular-nums text-foreground">
          {formatLkr(cow.price)}
        </strong>
      </CardContent>
    </Card>
  )
}

export function BrowseDashboard() {
  const [searchParams] = useSearchParams()
  const [query, setQuery] = useState(() => searchParams.get('q') || '')
  const [district, setDistrict] = useState('')
  const [breed, setBreed] = useState('')
  const [results, setResults] = useState<Cattle[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [syncTick, setSyncTick] = useState(0)

  useListingsSync(() => setSyncTick(tick => tick + 1))

  useEffect(() => {
    let active = true
    searchApprovedCattle({
      query: query.trim() || undefined,
      district: district || undefined,
      breed: breed || undefined,
    })
      .then(rows => {
        if (!active) return
        setResults(rows || [])
        setError('')
      })
      .catch(reason => {
        if (active) {
          setError(formatUserError(reason, 'Cattle could not be loaded.'))
        }
      })
      .finally(() => {
        if (active) setLoading(false)
      })
    return () => {
      active = false
    }
  }, [query, district, breed, syncTick])

  return (
    <>
      <PageHeading eyebrow="Marketplace" title="Cattle worth a closer look." />
      <Card className="mb-4 border-border/70 p-3 shadow-xs">
        <div className="flex flex-col gap-2.5 md:flex-row md:items-center">
          <div className="relative flex-1">
            <Search className="pointer-events-none absolute top-1/2 left-3 size-4 -translate-y-1/2 text-muted-foreground" />
            <Input
              value={query}
              onChange={event => {
                setLoading(true)
                setQuery(event.target.value)
              }}
              placeholder="Search breed, location or listing"
              className="bg-[#F6F7F2] pl-9"
            />
          </div>
          <Select
            value={district || '__all__'}
            onValueChange={val => {
              setLoading(true)
              setDistrict(val === '__all__' ? '' : val)
            }}
          >
            <SelectTrigger className="h-9 w-full bg-card md:w-48">
              <SelectValue placeholder="All districts" />
            </SelectTrigger>
            <SelectContent>
              <SelectItem value="__all__">All districts</SelectItem>
              {districts.map(item => (
                <SelectItem key={item} value={item}>
                  {item}
                </SelectItem>
              ))}
            </SelectContent>
          </Select>
          <Select
            value={breed || '__all__'}
            onValueChange={val => {
              setLoading(true)
              setBreed(val === '__all__' ? '' : val)
            }}
          >
            <SelectTrigger className="h-9 w-full bg-card md:w-44">
              <SelectValue placeholder="All breeds" />
            </SelectTrigger>
            <SelectContent>
              <SelectItem value="__all__">All breeds</SelectItem>
              {commonBreeds.map(item => (
                <SelectItem key={item} value={item}>
                  {item}
                </SelectItem>
              ))}
            </SelectContent>
          </Select>
        </div>
      </Card>

      <div className="mb-6 flex flex-wrap gap-5 text-xs text-muted-foreground">
        <span className="inline-flex items-center gap-1.5">
          <ShieldCheck className="size-4 text-[#27634A]" /> Approved listings only
        </span>
        <span className="inline-flex items-center gap-1.5">
          <Store className="size-4 text-[#27634A]" />{' '}
          {loading ? 'Searching...' : `${results.length} available`}
        </span>
        <span className="inline-flex items-center gap-1.5">
          <Bookmark className="size-4 text-[#27634A]" /> Save cattle to compare later
        </span>
      </div>

      {error && (
        <Alert variant="destructive" className="mb-4">
          <AlertDescription>{error}</AlertDescription>
        </Alert>
      )}
      {loading && (
        <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {[0, 1, 2].map(idx => (
            <Card key={idx} className="overflow-hidden py-0">
              <Skeleton className="h-44 w-full rounded-none" />
              <div className="space-y-2 p-4">
                <Skeleton className="h-3 w-24" />
                <Skeleton className="h-5 w-40" />
                <Skeleton className="h-4 w-28" />
              </div>
            </Card>
          ))}
        </div>
      )}
      {!loading && results.length > 0 && (
        <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {results.map(cow => (
            <DashboardCattleCard key={cow.id} cow={cow} />
          ))}
        </div>
      )}
      {!loading && !results.length && (
        <DashboardEmpty
          icon={Store}
          title="No cattle found"
          description="Try a different search, breed, or district."
        />
      )}
    </>
  )
}

export function SavedDashboard() {
  const [saved, setSaved] = useState<Cattle[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [syncTick, setSyncTick] = useState(0)

  useListingsSync(() => setSyncTick(tick => tick + 1), 'favourites')

  useEffect(() => {
    let active = true
    getSavedListings()
      .then(rows => {
        if (!active) return
        const mapped = (rows || [])
          .map((row): Cattle | null => {
            const listing = row.cow_listings as unknown as Record<string, unknown> | null
            if (!listing) return null
            const imgs = (listing.cow_images as { image_url: string }[] | undefined) || []
            const ageMonths = Number(listing.estimated_age_months || 0)
            return {
              id: String(listing.id),
              title: String(listing.title),
              breed: String(listing.breed),
              gender: String(listing.gender),
              age: Math.round(ageMonths / 12),
              ageMonths,
              district: String(listing.district),
              city: String(listing.city),
              dailyYield: Number(listing.daily_yield_liters),
              price: Number(listing.asking_price_lkr),
              health: String(listing.health_condition),
              vaccination: String(listing.vaccination_status),
              seller: 'Pasu seller',
              phone: '',
              image: String(imgs[0]?.image_url || ''),
              description: String(listing.description || ''),
            }
          })
          .filter((item): item is Cattle => item !== null)
        setSaved(mapped)
        setError('')
      })
      .catch(reason => {
        if (active) {
          setError(formatUserError(reason, 'Saved listings could not be loaded.'))
        }
      })
      .finally(() => {
        if (active) setLoading(false)
      })
    return () => {
      active = false
    }
  }, [syncTick])

  return (
    <>
      <PageHeading eyebrow="Saved listings" title="Your shortlist." />
      {error && (
        <Alert variant="destructive" className="mb-4">
          <AlertDescription>{error}</AlertDescription>
        </Alert>
      )}
      {loading ? (
        <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {[0, 1, 2].map(idx => (
            <Card key={idx} className="overflow-hidden py-0">
              <Skeleton className="h-44 w-full rounded-none" />
              <div className="space-y-2 p-4">
                <Skeleton className="h-3 w-24" />
                <Skeleton className="h-5 w-40" />
              </div>
            </Card>
          ))}
        </div>
      ) : saved.length ? (
        <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {saved.map(cow => (
            <DashboardCattleCard
              key={cow.id}
              cow={cow}
              onUnsave={id => setSaved(prev => prev.filter(item => item.id !== id))}
            />
          ))}
        </div>
      ) : (
        <DashboardEmpty
          icon={Bookmark}
          title="Nothing saved yet"
          description="Save cattle while browsing to build your shortlist."
          action={
            <Button asChild>
              <Link to="/dashboard/browse">Browse cattle</Link>
            </Button>
          }
        />
      )}
    </>
  )
}
