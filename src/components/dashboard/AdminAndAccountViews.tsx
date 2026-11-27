import { useCallback, useEffect, useRef, useState, type FormEvent } from 'react'
import {
  BadgeCheck,
  Check,
  Flag,
  Search,
  Settings,
  ShieldCheck,
  Trash2,
  Users as UsersIcon,
  X,
} from 'lucide-react'
import {
  updateProfile,
  uploadProfileAvatar,
  useAccount,
} from '@/auth'
import { districts, formatLkr } from '@/data'
import { notify } from '@/lib/notify'
import {
  createCommissionBracket,
  deleteCommissionBracket,
  getAdminAuditLogs,
  getAdminReports,
  getAdminUsers,
  getCommissionSettings,
  getPlatformSettings,
  grantUserRole,
  reviewAdminReport,
  reviewSellerVerification,
  savePlatformSetting,
  setSellerVerification,
  setUserSuspension,
  toggleCommissionBracket,
  type AdminReport,
  type AuditLogRow,
  type CommissionBracket,
  type PlatformSettingRow,
} from '@/services/admin'
import {
  getMyVerificationState,
  listVerificationRequests,
  requestVerification,
  sellerOf,
  verificationNote,
  type MyVerificationState,
  type VerificationRequest,
} from '@/services/verification'
import { SearchableDropdown } from '@/components/FormControls'
import { ReasonDialog } from '@/components/ReasonDialog'
import {
  DashboardEmpty,
  RowsSkeleton,
  StatusBadge,
} from '@/components/dashboard/DashboardPrimitives'
import { PageHeading } from '@/components/dashboard/DashboardShell'
import { Alert, AlertDescription, AlertTitle } from '@/components/ui/alert'
import { Avatar, AvatarFallback, AvatarImage } from '@/components/ui/avatar'
import { Button } from '@/components/ui/button'
import { Card, CardAction, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card'
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from '@/components/ui/dialog'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import { ScrollArea, ScrollBar } from '@/components/ui/scroll-area'
import { Skeleton } from '@/components/ui/skeleton'
import { Switch } from '@/components/ui/switch'
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from '@/components/ui/table'
import { Tabs, TabsList, TabsTrigger } from '@/components/ui/tabs'
import { Textarea } from '@/components/ui/textarea'

const REPORT_STATUS_TABS = [
  ['all', 'All'],
  ['open', 'Open'],
  ['investigating', 'Investigating'],
  ['resolved', 'Resolved'],
  ['dismissed', 'Dismissed'],
] as const

export function Users({
  embedded = false,
  refreshSignal = 0,
  onDataChanged,
}: {
  embedded?: boolean
  refreshSignal?: number
  onDataChanged?: () => void
} = {}) {
  const currentAccount = useAccount()
  const [search, setSearch] = useState('')
  const [rows, setRows] = useState<Record<string, unknown>[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [suspending, setSuspending] = useState<Record<string, unknown> | null>(null)
  const [roleTarget, setRoleTarget] = useState<Record<string, unknown> | null>(null)
  const [busyId, setBusyId] = useState('')

  useEffect(() => {
    let active = true
    getAdminUsers(search)
      .then(data => {
        if (active) {
          setRows((data || []) as Record<string, unknown>[])
          setError('')
        }
      })
      .catch(reason => {
        if (active) {
          setError(reason instanceof Error ? reason.message : 'Users could not be loaded.')
        }
      })
      .finally(() => {
        if (active) setLoading(false)
      })
    return () => {
      active = false
    }
  }, [search, refreshSignal])

  const suspend = async (row: Record<string, unknown>, reason?: string) => {
    const next = !row.is_suspended
    const id = String(row.id)
    setBusyId(id)
    try {
      await setUserSuspension(id, next, next ? reason : undefined)
      setRows(previous =>
        previous.map(item => (item.id === row.id ? { ...item, is_suspended: next } : item)),
      )
      notify(
        next ? 'Account suspended' : 'Account reactivated',
        String(row.full_name || row.email || 'Marketplace user'),
        next ? 'warning' : 'success',
      )
      onDataChanged?.()
    } catch (issue) {
      const message =
        issue instanceof Error ? issue.message : 'Account status could not be updated.'
      setError(message)
      notify('Account not updated', message, 'destructive')
    } finally {
      setBusyId('')
    }
  }

  const verify = async (row: Record<string, unknown>) => {
    const next = !row.is_verified
    const id = String(row.id)
    setBusyId(id)
    try {
      await setSellerVerification(id, next)
      setRows(previous =>
        previous.map(item => (item.id === row.id ? { ...item, is_verified: next } : item)),
      )
      notify(
        next ? 'Seller verified' : 'Verification removed',
        String(row.full_name || row.email || 'Marketplace user'),
        next ? 'success' : 'default',
      )
      onDataChanged?.()
    } catch (issue) {
      const message =
        issue instanceof Error ? issue.message : 'Seller verification could not be updated.'
      setError(message)
      notify('Verification not updated', message, 'destructive')
    } finally {
      setBusyId('')
    }
  }

  const toggleRole = async () => {
    if (!roleTarget) return
    const id = String(roleTarget.id)
    const nextRole = roleTarget.role === 'admin' ? 'user' : 'admin'
    setBusyId(id)
    try {
      await grantUserRole(id, nextRole)
      setRows(previous =>
        previous.map(item => (item.id === roleTarget.id ? { ...item, role: nextRole } : item)),
      )
      notify(
        'Role updated',
        `${String(roleTarget.full_name || roleTarget.email)} is now ${nextRole}.`,
        'success',
      )
      setRoleTarget(null)
      onDataChanged?.()
    } catch (issue) {
      notify(
        'Role change failed',
        issue instanceof Error ? issue.message : 'Could not update user role.',
        'destructive',
      )
    } finally {
      setBusyId('')
    }
  }

  return (
    <>
      {!embedded && <PageHeading eyebrow="Owner workspace" title="People make the marketplace." />}
      <ReasonDialog
        open={Boolean(suspending)}
        title="Suspend this account?"
        description="Suspending hides the account from the marketplace until you reactivate it."
        confirmLabel="Suspend account"
        busy={Boolean(busyId)}
        onCancel={() => setSuspending(null)}
        onConfirm={reason => {
          const row = suspending
          setSuspending(null)
          if (row) void suspend(row, reason)
        }}
      />
      <Dialog
        open={Boolean(roleTarget)}
        onOpenChange={open => {
          if (!open) setRoleTarget(null)
        }}
      >
        <DialogContent>
          <DialogHeader>
            <DialogTitle>
              {roleTarget?.role === 'admin' ? 'Remove admin role?' : 'Grant admin role?'}
            </DialogTitle>
            <DialogDescription>
              {roleTarget?.role === 'admin'
                ? `Return ${String(roleTarget?.full_name || roleTarget?.email)} to a standard marketplace user.`
                : `Give ${String(roleTarget?.full_name || roleTarget?.email)} full administrator access.`}
            </DialogDescription>
          </DialogHeader>
          <DialogFooter>
            <Button variant="outline" onClick={() => setRoleTarget(null)} disabled={Boolean(busyId)}>
              Cancel
            </Button>
            <Button onClick={toggleRole} disabled={Boolean(busyId)}>
              {busyId ? 'Updating…' : 'Confirm role change'}
            </Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>

      <div className="mb-4">
        <div className="relative w-full sm:w-80">
          <Search className="pointer-events-none absolute top-1/2 left-3 size-4 -translate-y-1/2 text-muted-foreground" />
          <Input
            placeholder="Search name, email or phone"
            value={search}
            onChange={event => setSearch(event.target.value)}
            className="bg-card pl-9"
          />
        </div>
      </div>
      {error && (
        <Alert variant="destructive" className="mb-4">
          <AlertDescription>{error}</AlertDescription>
        </Alert>
      )}
      <Card className="overflow-hidden border-border/70 py-0 shadow-xs">
        {loading ? (
          <RowsSkeleton count={4} />
        ) : rows.length ? (
          <ScrollArea className="w-full">
            <Table>
              <TableHeader className="bg-[#faf9f5]">
                <TableRow className="hover:bg-[#faf9f5]">
                  <TableHead className="px-3 text-[10px] tracking-[0.08em] text-muted-foreground uppercase">
                    User
                  </TableHead>
                  <TableHead className="px-3 text-[10px] tracking-[0.08em] text-muted-foreground uppercase">
                    Role
                  </TableHead>
                  <TableHead className="px-3 text-[10px] tracking-[0.08em] text-muted-foreground uppercase">
                    Location
                  </TableHead>
                  <TableHead className="px-3 text-[10px] tracking-[0.08em] text-muted-foreground uppercase">
                    Verification
                  </TableHead>
                  <TableHead className="px-3 text-[10px] tracking-[0.08em] text-muted-foreground uppercase">
                    Account
                  </TableHead>
                  <TableHead className="px-3 text-[10px] tracking-[0.08em] text-muted-foreground uppercase">
                    Actions
                  </TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {rows.map(row => {
                  const isSelf = currentAccount?.id === row.id
                  return (
                    <TableRow key={String(row.id)}>
                      <TableCell className="px-3 py-3">
                        <div className="flex items-center gap-2.5">
                          <Avatar size="sm">
                            <AvatarFallback className="bg-[#edeade] font-bold text-[#214535]">
                              {String(row.full_name || row.email || 'P')
                                .slice(0, 1)
                                .toUpperCase()}
                            </AvatarFallback>
                          </Avatar>
                          <div className="min-w-0">
                            <b className="block truncate text-sm font-semibold">
                              {String(row.full_name || 'Unnamed user')}
                            </b>
                            <small className="block max-w-[190px] truncate text-[11px] text-muted-foreground">
                              {String(row.email || row.phone_number || '')}
                            </small>
                          </div>
                        </div>
                      </TableCell>
                      <TableCell className="px-3">
                        <StatusBadge status={String(row.role)} />
                      </TableCell>
                      <TableCell className="px-3 text-xs">{String(row.district || '—')}</TableCell>
                      <TableCell className="px-3">
                        <div className="flex items-center gap-1.5">
                          <StatusBadge status={row.is_verified ? 'verified' : 'unverified'} />
                          <Button
                            variant="outline"
                            size="xs"
                            disabled={busyId === row.id}
                            onClick={() => void verify(row)}
                          >
                            {row.is_verified ? 'Remove' : 'Verify'}
                          </Button>
                        </div>
                      </TableCell>
                      <TableCell className="px-3">
                        <StatusBadge status={row.is_suspended ? 'suspended' : 'active'} />
                      </TableCell>
                      <TableCell className="px-3">
                        <div className="flex items-center gap-1.5">
                          {!isSelf && (
                            <Button
                              variant="outline"
                              size="xs"
                              disabled={busyId === row.id}
                              onClick={() =>
                                row.is_suspended ? void suspend(row) : setSuspending(row)
                              }
                            >
                              {row.is_suspended ? 'Reactivate' : 'Suspend'}
                            </Button>
                          )}
                          {!isSelf && (
                            <Button
                              variant="outline"
                              size="xs"
                              disabled={busyId === row.id}
                              onClick={() => setRoleTarget(row)}
                            >
                              {row.role === 'admin' ? 'Demote' : 'Make admin'}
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
            icon={UsersIcon}
            className="border-0"
            title="No users found"
            description="Try a different search."
          />
        )}
      </Card>
    </>
  )
}

export function AdminReports({
  embedded = false,
  refreshSignal = 0,
  onDataChanged,
}: {
  embedded?: boolean
  refreshSignal?: number
  onDataChanged?: () => void
} = {}) {
  const [statusFilter, setStatusFilter] = useState('')
  const [rows, setRows] = useState<AdminReport[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [busyId, setBusyId] = useState('')
  const [resolving, setResolving] = useState<{
    report: AdminReport
    status: 'resolved' | 'dismissed'
  } | null>(null)

  useEffect(() => {
    let active = true
    getAdminReports(statusFilter || undefined)
      .then(data => {
        if (!active) return
        setRows(data)
        setError('')
      })
      .catch(reason => {
        if (active) {
          setError(reason instanceof Error ? reason.message : 'Reports could not be loaded.')
        }
      })
      .finally(() => {
        if (active) setLoading(false)
      })
    return () => {
      active = false
    }
  }, [statusFilter, refreshSignal])

  const updateReport = async (
    id: string,
    nextStatus: 'investigating' | 'resolved' | 'dismissed',
    resolution?: string,
  ) => {
    setBusyId(id)
    try {
      await reviewAdminReport(id, nextStatus, resolution)
      setRows(prev =>
        prev.map(item =>
          item.id === id
            ? { ...item, status: nextStatus, resolution_notes: resolution || item.resolution_notes }
            : item,
        ),
      )
      notify('Report updated', `Marked as ${nextStatus}.`, 'success')
      onDataChanged?.()
    } catch (issue) {
      notify(
        'Report not updated',
        issue instanceof Error ? issue.message : 'Unable to update report.',
        'destructive',
      )
    } finally {
      setBusyId('')
    }
  }

  return (
    <>
      {!embedded && (
        <PageHeading eyebrow="Moderation queue" title="Keep the marketplace trustworthy." />
      )}
      <ReasonDialog
        open={Boolean(resolving)}
        title={
          resolving?.status === 'resolved' ? 'Resolve this report?' : 'Dismiss this report?'
        }
        description="Add a short resolution note for the audit log."
        confirmLabel={resolving?.status === 'resolved' ? 'Resolve report' : 'Dismiss report'}
        placeholder="Resolution details..."
        busy={Boolean(busyId)}
        onCancel={() => setResolving(null)}
        onConfirm={notes => {
          const target = resolving
          setResolving(null)
          if (target) void updateReport(target.report.id, target.status, notes)
        }}
      />

      <div className="mb-4">
        <Tabs
          value={statusFilter || 'all'}
          onValueChange={val => setStatusFilter(val === 'all' ? '' : val)}
        >
          <TabsList className="h-auto flex-wrap bg-card p-1 border border-border/70">
            {REPORT_STATUS_TABS.map(([value, label]) => (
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
        {loading ? (
          <RowsSkeleton count={4} />
        ) : rows.length ? (
          <div className="divide-y divide-border/70">
            {rows.map(row => (
              <div className="flex items-start gap-4 px-5 py-4" key={row.id}>
                <span className="grid size-9 shrink-0 place-items-center rounded-full bg-[#edeade] text-[#c86d4d]">
                  <Flag className="size-4" />
                </span>
                <div className="min-w-0 flex-1 space-y-1.5">
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <b className="text-sm font-semibold capitalize">
                      {row.category.replace(/_/g, ' ')}
                    </b>
                    <StatusBadge status={row.status} />
                  </div>
                  <small className="block text-[11px] text-muted-foreground">
                    Reported by {row.reporter?.full_name || row.reporter?.email || 'User'} ·{' '}
                    {new Date(row.created_at).toLocaleString('en-LK')}
                    {row.reported_listing?.title ? ` · Listing: ${row.reported_listing.title}` : ''}
                  </small>
                  <p className="text-xs leading-relaxed text-foreground">{row.description}</p>
                  {row.resolution_notes && (
                    <small className="block text-[11px] text-muted-foreground">
                      Resolution: {row.resolution_notes}
                    </small>
                  )}
                  {row.status !== 'resolved' && row.status !== 'dismissed' && (
                    <div className="flex flex-wrap gap-2 pt-2">
                      {row.status === 'open' && (
                        <Button
                          variant="outline"
                          size="xs"
                          disabled={busyId === row.id}
                          onClick={() => void updateReport(row.id, 'investigating')}
                        >
                          Investigate
                        </Button>
                      )}
                      <Button
                        size="xs"
                        disabled={busyId === row.id}
                        onClick={() => setResolving({ report: row, status: 'resolved' })}
                      >
                        Resolve
                      </Button>
                      <Button
                        variant="outline"
                        size="xs"
                        disabled={busyId === row.id}
                        onClick={() => setResolving({ report: row, status: 'dismissed' })}
                      >
                        Dismiss
                      </Button>
                    </div>
                  )}
                </div>
              </div>
            ))}
          </div>
        ) : (
          <DashboardEmpty
            icon={Check}
            className="border-0"
            title="No reports found"
            description="Submitted listing and conversation reports will appear here."
          />
        )}
      </Card>
    </>
  )
}

export function Commission({
  embedded = false,
  refreshSignal = 0,
}: {
  embedded?: boolean
  refreshSignal?: number
} = {}) {
  const [rows, setRows] = useState<CommissionBracket[]>([])
  const [settings, setSettings] = useState<PlatformSettingRow[]>([])
  const [auditLogs, setAuditLogs] = useState<AuditLogRow[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [minPrice, setMinPrice] = useState('')
  const [maxPrice, setMaxPrice] = useState('')
  const [pct, setPct] = useState('')
  const [savingBracket, setSavingBracket] = useState(false)
  const [supportEmailInput, setSupportEmailInput] = useState('hello@pasu.lk')
  const [maxImagesInput, setMaxImagesInput] = useState('6')
  const [approvalRequiredInput, setApprovalRequiredInput] = useState(true)
  const [savingSettings, setSavingSettings] = useState(false)

  const applyCommissionState = useCallback(
    (brackets: CommissionBracket[], platformRows: PlatformSettingRow[], logs: AuditLogRow[]) => {
      setRows(brackets)
      setSettings(platformRows)
      setAuditLogs(logs)
      const emailRow = platformRows.find(r => r.key === 'support_email')
      const maxRow = platformRows.find(r => r.key === 'max_listing_images')
      const approvalRow = platformRows.find(r => r.key === 'listing_requires_approval')
      if (typeof emailRow?.value === 'string') setSupportEmailInput(emailRow.value)
      if (maxRow?.value !== undefined) setMaxImagesInput(String(maxRow.value))
      if (typeof approvalRow?.value === 'boolean') setApprovalRequiredInput(approvalRow.value)
      setError('')
    },
    [],
  )

  const loadAll = useCallback(() => {
    setLoading(true)
    Promise.all([getCommissionSettings(), getPlatformSettings(), getAdminAuditLogs()])
      .then(([brackets, platformRows, logs]) => applyCommissionState(brackets, platformRows, logs))
      .catch(reason =>
        setError(
          reason instanceof Error ? reason.message : 'Commission settings could not be loaded.',
        ),
      )
      .finally(() => setLoading(false))
  }, [applyCommissionState])

  useEffect(() => {
    let active = true
    Promise.all([getCommissionSettings(), getPlatformSettings(), getAdminAuditLogs()])
      .then(([brackets, platformRows, logs]) => {
        if (active) applyCommissionState(brackets, platformRows, logs)
      })
      .catch(reason => {
        if (active) {
          setError(
            reason instanceof Error ? reason.message : 'Commission settings could not be loaded.',
          )
        }
      })
      .finally(() => {
        if (active) setLoading(false)
      })
    return () => {
      active = false
    }
  }, [applyCommissionState, refreshSignal])

  const addBracket = async (event: FormEvent) => {
    event.preventDefault()
    const min = Number(minPrice)
    const max = maxPrice.trim() ? Number(maxPrice) : null
    const rate = Number(pct)
    if (!Number.isFinite(min) || min < 0 || !Number.isFinite(rate) || rate < 0 || rate > 100) {
      setError('Enter valid bracket amounts and a commission percentage between 0 and 100.')
      return
    }
    if (max !== null && max <= min) {
      setError('Maximum price must be greater than minimum price.')
      return
    }
    setSavingBracket(true)
    setError('')
    try {
      await createCommissionBracket({
        minimum_price_lkr: min,
        maximum_price_lkr: max,
        commission_percentage: rate,
      })
      setMinPrice('')
      setMaxPrice('')
      setPct('')
      notify('Commission bracket added', undefined, 'success')
      loadAll()
    } catch (issue) {
      setError(issue instanceof Error ? issue.message : 'Could not save commission bracket.')
    } finally {
      setSavingBracket(false)
    }
  }

  const saveSettings = async (event: FormEvent) => {
    event.preventDefault()
    setSavingSettings(true)
    setError('')
    try {
      await Promise.all([
        savePlatformSetting('support_email', supportEmailInput.trim()),
        savePlatformSetting('max_listing_images', Number(maxImagesInput) || 6),
        savePlatformSetting('listing_requires_approval', approvalRequiredInput),
      ])
      notify('Platform settings saved', undefined, 'success')
      loadAll()
    } catch (issue) {
      setError(issue instanceof Error ? issue.message : 'Could not save platform settings.')
    } finally {
      setSavingSettings(false)
    }
  }

  return (
    <>
      {!embedded && (
        <PageHeading eyebrow="Owner workspace" title="Keep the model transparent." />
      )}
      {error && (
        <Alert variant="destructive" className="mb-4">
          <AlertDescription>{error}</AlertDescription>
        </Alert>
      )}
      {loading ? (
        <div className="grid gap-5 lg:grid-cols-2">
          <Card className="p-6">
            <RowsSkeleton count={4} />
          </Card>
          <Card className="p-6">
            <RowsSkeleton count={4} />
          </Card>
        </div>
      ) : (
        <div className="space-y-5">
          <div className="grid gap-5 lg:grid-cols-[1.35fr_1fr]">
            <Card className="border-border/70 shadow-xs">
              <CardHeader>
                <CardDescription className="text-[10px] font-bold tracking-[0.12em] text-[#c86d4d] uppercase">
                  Commission brackets
                </CardDescription>
                <CardTitle className="text-lg font-semibold">Rates shown at agreement</CardTitle>
                <CardAction>
                  <StatusBadge status="live" />
                </CardAction>
              </CardHeader>
              <CardContent>
                {rows.length ? (
                  <div className="divide-y divide-border/70">
                    {rows.map(row => (
                      <div className="flex items-center justify-between gap-3 py-3 text-xs" key={row.id}>
                        <span className="flex-1 font-medium tabular-nums">
                          {formatLkr(Number(row.minimum_price_lkr))} –{' '}
                          {row.maximum_price_lkr
                            ? formatLkr(Number(row.maximum_price_lkr))
                            : 'above'}
                        </span>
                        <b className="mr-3 text-sm tabular-nums">{row.commission_percentage}%</b>
                        <div className="flex items-center gap-2">
                          <Button
                            variant="outline"
                            size="xs"
                            onClick={() =>
                              toggleCommissionBracket(row.id, !row.is_active)
                                .then(loadAll)
                                .catch(e =>
                                  setError(e instanceof Error ? e.message : 'Update failed'),
                                )
                            }
                          >
                            {row.is_active ? 'Active' : 'Inactive'}
                          </Button>
                          <Button
                            variant="ghost"
                            size="icon-sm"
                            aria-label="Delete bracket"
                            className="text-muted-foreground hover:text-destructive"
                            onClick={() =>
                              deleteCommissionBracket(row.id)
                                .then(loadAll)
                                .catch(e =>
                                  setError(e instanceof Error ? e.message : 'Delete failed'),
                                )
                            }
                          >
                            <Trash2 className="size-4" />
                          </Button>
                        </div>
                      </div>
                    ))}
                  </div>
                ) : (
                  <DashboardEmpty
                    icon={Settings}
                    className="border-0 py-8"
                    title="No commission rules"
                    description="Add a commission bracket on the right to get started."
                  />
                )}
              </CardContent>
            </Card>

            <Card className="border-border/70 shadow-xs">
              <CardHeader>
                <CardDescription className="text-[10px] font-bold tracking-[0.12em] text-[#c86d4d] uppercase">
                  Add bracket
                </CardDescription>
                <CardTitle className="text-lg font-semibold">New commission tier</CardTitle>
              </CardHeader>
              <CardContent>
                <form className="grid gap-4" onSubmit={addBracket}>
                  <div className="grid gap-2">
                    <Label htmlFor="min-bracket">Minimum price (LKR)</Label>
                    <Input
                      id="min-bracket"
                      required
                      type="number"
                      min="0"
                      value={minPrice}
                      onChange={e => setMinPrice(e.target.value)}
                      placeholder="0"
                    />
                  </div>
                  <div className="grid gap-2">
                    <Label htmlFor="max-bracket">
                      Maximum price (LKR, leave blank for no cap)
                    </Label>
                    <Input
                      id="max-bracket"
                      type="number"
                      min="1"
                      value={maxPrice}
                      onChange={e => setMaxPrice(e.target.value)}
                      placeholder="300000"
                    />
                  </div>
                  <div className="grid gap-2">
                    <Label htmlFor="pct-bracket">Commission (%)</Label>
                    <Input
                      id="pct-bracket"
                      required
                      type="number"
                      min="0"
                      max="100"
                      step="0.1"
                      value={pct}
                      onChange={e => setPct(e.target.value)}
                      placeholder="3.5"
                    />
                  </div>
                  <Button type="submit" disabled={savingBracket} className="w-full">
                    {savingBracket ? 'Saving…' : 'Add commission bracket'}
                  </Button>
                </form>
              </CardContent>
            </Card>
          </div>

          <div className="grid gap-5 lg:grid-cols-[1.35fr_1fr]">
            <Card className="border-border/70 shadow-xs">
              <CardHeader>
                <CardDescription className="text-[10px] font-bold tracking-[0.12em] text-[#c86d4d] uppercase">
                  Platform settings
                </CardDescription>
                <CardTitle className="text-lg font-semibold">General configuration</CardTitle>
                <CardAction>
                  <StatusBadge status="outline" label={`${settings.length} keys`} />
                </CardAction>
              </CardHeader>
              <CardContent>
                <form className="grid gap-4" onSubmit={saveSettings}>
                  <div className="grid gap-2">
                    <Label htmlFor="support-email">Support email</Label>
                    <Input
                      id="support-email"
                      required
                      type="email"
                      value={supportEmailInput}
                      onChange={e => setSupportEmailInput(e.target.value)}
                    />
                  </div>
                  <div className="grid gap-2">
                    <Label htmlFor="max-images">Max photos per listing</Label>
                    <Input
                      id="max-images"
                      required
                      type="number"
                      min="1"
                      max="12"
                      value={maxImagesInput}
                      onChange={e => setMaxImagesInput(e.target.value)}
                    />
                  </div>
                  <div className="flex items-center justify-between gap-4 rounded-lg border border-border/70 bg-muted/40 p-3">
                    <Label htmlFor="approval-required" className="text-xs font-medium leading-snug">
                      Require administrator approval before new listings go live
                    </Label>
                    <Switch
                      id="approval-required"
                      checked={approvalRequiredInput}
                      onCheckedChange={setApprovalRequiredInput}
                    />
                  </div>
                  <Button type="submit" disabled={savingSettings} className="w-full sm:w-auto">
                    {savingSettings ? 'Saving…' : 'Save platform settings'}
                  </Button>
                </form>
              </CardContent>
            </Card>

            <Card className="border-border/70 shadow-xs">
              <CardHeader>
                <CardDescription className="text-[10px] font-bold tracking-[0.12em] text-[#c86d4d] uppercase">
                  Audit trail
                </CardDescription>
                <CardTitle className="text-lg font-semibold">
                  Recent administrator actions
                </CardTitle>
              </CardHeader>
              <CardContent>
                {auditLogs.length ? (
                  <ScrollArea className="max-h-72 pr-2">
                    <div className="divide-y divide-border/70">
                      {auditLogs.slice(0, 8).map(log => (
                        <div className="flex items-start justify-between gap-3 py-2.5" key={log.id}>
                          <div>
                            <b className="block text-xs font-semibold capitalize">
                              {log.action_type.replace(/_/g, ' ')}
                            </b>
                            <small className="text-[11px] text-muted-foreground">
                              {log.target_entity} ·{' '}
                              {log.admin?.full_name || log.admin?.email || 'Admin'}
                              {log.reason ? ` · "${log.reason}"` : ''}
                            </small>
                          </div>
                          <small className="shrink-0 text-[11px] text-muted-foreground tabular-nums">
                            {new Date(log.created_at).toLocaleDateString('en-LK')}
                          </small>
                        </div>
                      ))}
                    </div>
                  </ScrollArea>
                ) : (
                  <p className="text-xs text-muted-foreground">
                    No administrator audit entries recorded yet.
                  </p>
                )}
              </CardContent>
            </Card>
          </div>
        </div>
      )}
    </>
  )
}

export function VerificationQueue({
  embedded = false,
  refreshSignal = 0,
  onDataChanged,
}: {
  embedded?: boolean
  refreshSignal?: number
  onDataChanged?: () => void
} = {}) {
  const [rows, setRows] = useState<VerificationRequest[]>([])
  const [error, setError] = useState('')
  const [busy, setBusy] = useState('')
  const [loading, setLoading] = useState(true)
  const [rejecting, setRejecting] = useState<VerificationRequest | null>(null)

  useEffect(() => {
    let active = true
    listVerificationRequests('pending')
      .then(data => {
        if (active) setRows(data)
      })
      .catch(reason => {
        if (active) {
          setError(
            reason instanceof Error ? reason.message : 'Verification requests could not be loaded.',
          )
        }
      })
      .finally(() => {
        if (active) setLoading(false)
      })
    return () => {
      active = false
    }
  }, [refreshSignal])

  const decide = async (
    row: VerificationRequest,
    decision: 'approved' | 'rejected',
    reason?: string,
  ) => {
    setBusy(row.id)
    try {
      await reviewSellerVerification(row.id, decision, reason)
      setRows(previous => previous.filter(item => item.id !== row.id))
      notify(
        decision === 'approved' ? 'Seller verified' : 'Verification declined',
        decision === 'approved' ? 'Their listings now carry the verified badge.' : reason,
        decision === 'approved' ? 'success' : 'default',
      )
      onDataChanged?.()
    } catch (issue) {
      const message =
        issue instanceof Error ? issue.message : 'Verification decision could not be saved.'
      setError(message)
      notify('Decision not saved', message, 'destructive')
    } finally {
      setBusy('')
    }
  }

  return (
    <>
      {!embedded && (
        <PageHeading eyebrow="Seller verification" title="Trust, checked in person." />
      )}
      <ReasonDialog
        open={Boolean(rejecting)}
        title="Decline this verification?"
        description="Say what the seller still needs to provide before they can be verified."
        confirmLabel="Decline verification"
        busy={Boolean(busy)}
        onCancel={() => setRejecting(null)}
        onConfirm={reason => {
          const row = rejecting
          setRejecting(null)
          if (row) void decide(row, 'rejected', reason)
        }}
      />
      <Alert className="mb-6 border-l-4 border-l-[#c8df71] bg-[#e9f0d7]">
        <BadgeCheck className="size-4 text-[#214535]" />
        <AlertTitle>{rows.length} sellers waiting for verification</AlertTitle>
        <AlertDescription className="text-[#516351]">
          Approving sets the verified badge on every listing that seller owns.
        </AlertDescription>
      </Alert>
      {error && (
        <Alert variant="destructive" className="mb-4">
          <AlertDescription>{error}</AlertDescription>
        </Alert>
      )}
      <Card className="overflow-hidden border-border/70 py-0 shadow-xs">
        {loading ? (
          <RowsSkeleton count={3} />
        ) : rows.length ? (
          <div className="divide-y divide-border/70">
            {rows.map(row => {
              const seller = sellerOf(row)
              const note = verificationNote(row.documents)
              return (
                <div className="flex items-start gap-4 px-5 py-4" key={row.id}>
                  <Avatar>
                    <AvatarFallback className="bg-[#edeade] font-bold text-[#214535]">
                      {(seller?.full_name || 'P').slice(0, 1).toUpperCase()}
                    </AvatarFallback>
                  </Avatar>
                  <div className="min-w-0 flex-1 space-y-1.5">
                    <div className="flex flex-wrap items-center justify-between gap-2">
                      <b className="text-sm font-semibold">
                        {seller?.full_name || 'Unnamed seller'}
                      </b>
                      <StatusBadge
                        status="pending"
                        label={seller?.is_verified ? 'Already verified' : 'Pending'}
                      />
                    </div>
                    <small className="block text-[11px] text-muted-foreground">
                      {seller?.email || 'No email on file'} · {seller?.district || 'Unknown district'}{' '}
                      · requested {new Date(row.created_at).toLocaleDateString('en-LK')}
                    </small>
                    {note && <p className="text-xs leading-relaxed text-foreground">{note}</p>}
                    <div className="flex flex-wrap gap-2 pt-2">
                      <Button
                        size="xs"
                        disabled={busy === row.id}
                        onClick={() => void decide(row, 'approved')}
                      >
                        {busy === row.id ? 'Saving...' : 'Approve seller'}
                      </Button>
                      <Button
                        variant="outline"
                        size="xs"
                        disabled={busy === row.id}
                        onClick={() => setRejecting(row)}
                      >
                        Reject
                      </Button>
                    </div>
                  </div>
                </div>
              )
            })}
          </div>
        ) : (
          <DashboardEmpty
            icon={Check}
            className="border-0"
            title="No requests waiting"
            description="Sellers who ask to be verified will appear here."
          />
        )}
      </Card>
    </>
  )
}

export function MyVerification() {
  const [state, setState] = useState<MyVerificationState | null>(null)
  const [loading, setLoading] = useState(true)
  const [note, setNote] = useState('')
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState('')

  useEffect(() => {
    getMyVerificationState()
      .then(setState)
      .catch(reason =>
        setError(
          reason instanceof Error ? reason.message : 'Your verification status could not be loaded.',
        ),
      )
      .finally(() => setLoading(false))
  }, [])

  const submit = async (event: FormEvent) => {
    event.preventDefault()
    setBusy(true)
    setError('')
    try {
      await requestVerification(note)
      setNote('')
      setState(await getMyVerificationState())
      notify('Verification requested', 'An administrator will review your details.', 'success')
    } catch (issue) {
      setError(issue instanceof Error ? issue.message : 'Your request could not be sent.')
    } finally {
      setBusy(false)
    }
  }

  const request = state?.request || null
  const verified = Boolean(state?.verified) || request?.status === 'approved'
  const pending = request?.status === 'pending' && !verified
  const rejected = request?.status === 'rejected' && !verified

  return (
    <>
      <PageHeading eyebrow="Seller verification" title="Get the verified badge." />
      <p className="mb-6 max-w-xl text-sm leading-relaxed text-muted-foreground">
        Verified sellers show a badge on every listing. The owner checks your details before
        approving, so buyers know the cattle and the person behind them are real.
      </p>
      {error && (
        <Alert variant="destructive" className="mb-4">
          <AlertDescription>{error}</AlertDescription>
        </Alert>
      )}
      {loading ? (
        <Card className="p-6">
          <Skeleton className="h-6 w-48" />
          <Skeleton className="mt-2 h-4 w-72" />
        </Card>
      ) : (
        <div className="space-y-4">
          {verified && (
            <Alert className="border-l-4 border-l-[#c8df71] bg-[#e9f0d7]">
              <BadgeCheck className="size-4 text-[#214535]" />
              <AlertTitle>You are a verified seller</AlertTitle>
              <AlertDescription className="text-[#516351]">
                Your listings carry the verified badge in the marketplace.
              </AlertDescription>
            </Alert>
          )}
          {request && pending && (
            <Alert className="border-l-4 border-l-[#e0ba6c] bg-[#fbf5e6]">
              <ShieldCheck className="size-4 text-[#8a5d22]" />
              <AlertTitle>Your request is under review</AlertTitle>
              <AlertDescription className="space-y-1 text-[#78592b]">
                <span className="block">
                  Sent {new Date(request.created_at).toLocaleDateString('en-LK')}. The owner will
                  approve or reject it.
                </span>
                {verificationNote(request.documents) && (
                  <span className="block text-xs text-muted-foreground">
                    {verificationNote(request.documents)}
                  </span>
                )}
              </AlertDescription>
            </Alert>
          )}
          {request && rejected && (
            <Alert variant="destructive" className="border-l-4 border-l-[#c86d4d] bg-[#f8ece6]">
              <X className="size-4" />
              <AlertTitle>Your last request was not approved</AlertTitle>
              <AlertDescription className="space-y-1">
                <span className="block">{request.rejection_reason || 'No reason was recorded.'}</span>
                <span className="block text-xs">
                  You can send a new request once you have addressed it.
                </span>
              </AlertDescription>
            </Alert>
          )}
          {!verified && !pending && (
            <Card className="max-w-2xl border-border/70 shadow-xs">
              <CardHeader>
                <CardDescription className="text-[10px] font-bold tracking-[0.12em] text-[#c86d4d] uppercase">
                  Request verification
                </CardDescription>
                <CardTitle className="text-xl font-medium">Tell the owner what to check</CardTitle>
              </CardHeader>
              <CardContent>
                <form className="grid gap-4" onSubmit={submit}>
                  <div className="grid gap-2">
                    <Label htmlFor="verification-note">Anything we should know?</Label>
                    <Textarea
                      id="verification-note"
                      value={note}
                      onChange={event => setNote(event.target.value)}
                      maxLength={500}
                      rows={4}
                      placeholder="Farm name, veterinary records, years of experience, or the officer who can vouch for you."
                    />
                  </div>
                  <Button type="submit" disabled={busy} className="w-full sm:w-auto">
                    {busy ? 'Sending...' : 'Request verification'}
                  </Button>
                </form>
              </CardContent>
            </Card>
          )}
        </div>
      )}
    </>
  )
}

export function Profile({ embedded = false }: { embedded?: boolean } = {}) {
  const account = useAccount()!
  const [name, setName] = useState(account.name)
  const [email, setEmail] = useState(account.email)
  const [phone, setPhone] = useState(account.phone)
  const [district, setDistrict] = useState(account.district)
  const [city, setCity] = useState(account.city)
  const [address, setAddress] = useState(account.address || '')
  const [saved, setSaved] = useState(false)
  const [saving, setSaving] = useState(false)
  const [uploadingPhoto, setUploadingPhoto] = useState(false)
  const [error, setError] = useState('')
  const photoInputRef = useRef<HTMLInputElement>(null)

  const save = async (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault()
    setSaving(true)
    setSaved(false)
    setError('')
    try {
      await updateProfile({ name, email, phone, district, city, address })
      setSaved(true)
      notify('Profile updated', 'Your details are saved.', 'success')
    } catch (reason) {
      setError(reason instanceof Error ? reason.message : 'Profile could not be saved.')
    } finally {
      setSaving(false)
    }
  }

  const onPhotoChange = async (file?: File) => {
    if (!file) return
    setUploadingPhoto(true)
    setError('')
    try {
      await uploadProfileAvatar(file)
      notify('Profile photo updated', undefined, 'success')
    } catch (reason) {
      setError(reason instanceof Error ? reason.message : 'Could not update profile photo.')
    } finally {
      setUploadingPhoto(false)
    }
  }

  return (
    <>
      {!embedded && <PageHeading eyebrow="Account" title="Keep your details current." />}
      <Card className="border-border/70 shadow-xs">
        <CardContent className="p-6">
          <form className="space-y-6" onSubmit={save}>
            <div className="flex flex-wrap items-center gap-4 border-b border-border pb-6">
              <Avatar className="size-14">
                {account.profileImageUrl && (
                  <AvatarImage src={account.profileImageUrl} alt={account.name} />
                )}
                <AvatarFallback className="bg-[#c8df71] text-lg font-bold text-[#214535]">
                  {account.name.slice(0, 1).toUpperCase()}
                </AvatarFallback>
              </Avatar>
              <div className="min-w-0 flex-1">
                <h2 className="text-lg font-medium text-foreground">{account.name}</h2>
                <p className="text-xs text-muted-foreground">
                  Marketplace account · {account.phone || account.email}
                </p>
              </div>
              <input
                ref={photoInputRef}
                type="file"
                accept="image/jpeg,image/png,image/webp"
                className="hidden-file-input"
                onChange={event => {
                  void onPhotoChange(event.target.files?.[0])
                  event.target.value = ''
                }}
              />
              <Button
                type="button"
                variant="outline"
                className="bg-card"
                disabled={uploadingPhoto}
                onClick={() => photoInputRef.current?.click()}
              >
                {uploadingPhoto ? 'Uploading…' : 'Change photo'}
              </Button>
            </div>

            <div className="grid gap-4 md:grid-cols-2">
              <div className="grid gap-2">
                <Label htmlFor="profile-name">Full name</Label>
                <Input
                  id="profile-name"
                  name="name"
                  required
                  value={name}
                  onChange={event => {
                    setName(event.target.value)
                    setSaved(false)
                  }}
                />
              </div>
              <div className="grid gap-2">
                <Label htmlFor="profile-email">Email address</Label>
                <Input
                  id="profile-email"
                  name="email"
                  required
                  type="email"
                  value={email}
                  onChange={event => {
                    setEmail(event.target.value)
                    setSaved(false)
                  }}
                />
              </div>
              <div className="grid gap-2">
                <Label htmlFor="profile-phone">Phone number</Label>
                <Input
                  id="profile-phone"
                  name="phone"
                  required
                  value={phone}
                  onChange={event => {
                    setPhone(event.target.value)
                    setSaved(false)
                  }}
                />
              </div>
              <div className="grid gap-1">
                <SearchableDropdown
                  name="district"
                  label="District"
                  value={district}
                  options={districts}
                  onChange={value => {
                    setDistrict(value)
                    setSaved(false)
                  }}
                  required
                />
              </div>
              <div className="grid gap-2">
                <Label htmlFor="profile-city">City / area</Label>
                <Input
                  id="profile-city"
                  name="city"
                  required
                  value={city}
                  onChange={event => {
                    setCity(event.target.value)
                    setSaved(false)
                  }}
                  placeholder="Your village or town"
                />
              </div>
              <div className="grid gap-2 md:col-span-2">
                <Label htmlFor="profile-address">Address</Label>
                <Textarea
                  id="profile-address"
                  name="address"
                  rows={3}
                  value={address}
                  onChange={event => {
                    setAddress(event.target.value)
                    setSaved(false)
                  }}
                  placeholder="Your farm or home address"
                />
              </div>
            </div>

            {error && (
              <Alert variant="destructive">
                <AlertDescription>{error}</AlertDescription>
              </Alert>
            )}

            <Button type="submit" disabled={saving}>
              {saving ? 'Saving…' : saved ? 'Changes saved' : 'Save changes'}
            </Button>
          </form>
        </CardContent>
      </Card>
    </>
  )
}
