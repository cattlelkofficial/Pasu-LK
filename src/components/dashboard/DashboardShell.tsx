import { useEffect, useState, type FormEvent, type ReactNode } from 'react'
import { Link, Navigate, useLocation, useNavigate } from 'react-router-dom'
import {
  BadgeCheck,
  Bell,
  ChevronDown,
  CircleUserRound,
  ClipboardCheck,
  ExternalLink,
  FilePlus2,
  Heart,
  LayoutDashboard,
  Leaf,
  LogOut,
  MessageCircle,
  Search,
  ShieldAlert,
  Store,
} from 'lucide-react'
import { isProfileComplete, signOutAccount, useAccount } from '@/auth'
import { getUnreadNotificationCount } from '@/services/dashboard'
import { ADMIN_PRIMARY_TABS, type AdminTab } from '@/components/dashboard/adminTypes'
import { Alert, AlertAction, AlertDescription, AlertTitle } from '@/components/ui/alert'
import { Avatar, AvatarFallback, AvatarImage } from '@/components/ui/avatar'
import {
  Breadcrumb,
  BreadcrumbItem,
  BreadcrumbLink,
  BreadcrumbList,
  BreadcrumbPage,
  BreadcrumbSeparator,
} from '@/components/ui/breadcrumb'
import { Button } from '@/components/ui/button'
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuLabel,
  DropdownMenuSeparator,
  DropdownMenuTrigger,
} from '@/components/ui/dropdown-menu'
import { Input } from '@/components/ui/input'
import { Progress } from '@/components/ui/progress'
import { Separator } from '@/components/ui/separator'
import {
  Sidebar,
  SidebarContent,
  SidebarFooter,
  SidebarGroup,
  SidebarGroupContent,
  SidebarGroupLabel,
  SidebarHeader,
  SidebarInset,
  SidebarMenu,
  SidebarMenuBadge,
  SidebarMenuButton,
  SidebarMenuItem,
  SidebarProvider,
  SidebarRail,
  SidebarTrigger,
  useSidebar,
} from '@/components/ui/sidebar'
import { TooltipProvider } from '@/components/ui/tooltip'

type UserMenuItem = { label: string; path: string; icon: typeof LayoutDashboard }

const marketplaceMenu: UserMenuItem[] = [
  { label: 'Overview', path: '/dashboard', icon: LayoutDashboard },
  { label: 'Browse cattle', path: '/dashboard/browse', icon: Store },
  { label: 'Saved listings', path: '/dashboard/saved', icon: Heart },
  { label: 'My listings', path: '/dashboard/listings', icon: Store },
  { label: 'Add new cattle', path: '/dashboard/add-listing', icon: FilePlus2 },
  { label: 'My enquiries', path: '/dashboard/enquiries', icon: MessageCircle },
  { label: 'Messages', path: '/dashboard/messages', icon: MessageCircle },
  { label: 'Transactions', path: '/dashboard/transactions', icon: ClipboardCheck },
  { label: 'Get verified', path: '/dashboard/verification', icon: BadgeCheck },
]

function NavItemsList({
  isAdmin,
  activeAdminTab,
  onSelectAdminTab,
  adminBadges,
}: {
  isAdmin: boolean
  activeAdminTab?: AdminTab
  onSelectAdminTab?: (tab: AdminTab) => void
  adminBadges?: Partial<Record<AdminTab, number>>
}) {
  const location = useLocation()
  const { setOpenMobile } = useSidebar()

  if (isAdmin && onSelectAdminTab) {
    return (
      <SidebarMenu>
        {ADMIN_PRIMARY_TABS.map(item => {
          const Icon = item.icon || LayoutDashboard
          const active = activeAdminTab === item.tab
          const badge = adminBadges?.[item.tab]
          return (
            <SidebarMenuItem key={item.tab}>
              <SidebarMenuButton
                isActive={active}
                tooltip={item.label}
                onClick={() => {
                  onSelectAdminTab(item.tab)
                  setOpenMobile(false)
                }}
                className="h-10 rounded-md px-3 text-[13px] text-sidebar-foreground/85 data-[active=true]:bg-sidebar-accent data-[active=true]:text-white data-[active=true]:shadow-[inset_3px_0_0_var(--sidebar-primary)]"
              >
                <Icon className="size-4 shrink-0" />
                <span>{item.label}</span>
              </SidebarMenuButton>
              {typeof badge === 'number' && badge > 0 && (
                <SidebarMenuBadge className="bg-[#c8df71] text-[10px] font-bold text-[#17231d]">
                  {badge}
                </SidebarMenuBadge>
              )}
            </SidebarMenuItem>
          )
        })}
      </SidebarMenu>
    )
  }

  return (
    <SidebarMenu>
      {marketplaceMenu.map(item => {
        const Icon = item.icon
        const active =
          location.pathname === item.path ||
          (item.path !== '/dashboard' && location.pathname.startsWith(item.path + '/'))
        return (
          <SidebarMenuItem key={item.path}>
            <SidebarMenuButton
              asChild
              isActive={active}
              tooltip={item.label}
              className="h-10 rounded-md px-3 text-[13px] text-sidebar-foreground/85 data-[active=true]:bg-sidebar-accent data-[active=true]:text-white data-[active=true]:shadow-[inset_3px_0_0_var(--sidebar-primary)]"
            >
              <Link to={item.path} onClick={() => setOpenMobile(false)}>
                <Icon className="size-4 shrink-0" />
                <span>{item.label}</span>
              </Link>
            </SidebarMenuButton>
          </SidebarMenuItem>
        )
      })}
    </SidebarMenu>
  )
}

export function DashboardShell({
  children,
  activeAdminTab,
  onSelectAdminTab,
  adminBadges,
}: {
  children: ReactNode
  activeAdminTab?: AdminTab
  onSelectAdminTab?: (tab: AdminTab, searchQuery?: string) => void
  adminBadges?: Partial<Record<AdminTab, number>>
}) {
  const account = useAccount()
  const location = useLocation()
  const navigate = useNavigate()
  const [unreadNotifications, setUnreadNotifications] = useState(0)
  const [workspaceQuery, setWorkspaceQuery] = useState('')

  const accountId = account?.id
  useEffect(() => {
    if (!accountId) return
    let active = true
    getUnreadNotificationCount()
      .then(count => {
        if (active) setUnreadNotifications(count)
      })
      .catch(() => undefined)
    return () => {
      active = false
    }
  }, [accountId, location.pathname, activeAdminTab])

  if (!account) return <Navigate to="/login" replace state={{ from: location.pathname }} />

  const isAdmin = account.role === 'admin'
  const profilePath = isAdmin ? '/admin' : '/dashboard/profile'
  const notificationsPath = isAdmin ? '/admin' : '/dashboard/notifications'
  const completedFields = [
    account.name,
    account.email,
    account.phone,
    account.district,
    account.city,
  ].filter(Boolean).length

  const submitWorkspaceSearch = (event: FormEvent) => {
    event.preventDefault()
    const trimmed = workspaceQuery.trim()
    if (isAdmin && onSelectAdminTab) {
      onSelectAdminTab('listings', trimmed)
      return
    }
    const base = isAdmin ? '/admin' : '/dashboard/browse'
    navigate(trimmed ? `${base}?q=${encodeURIComponent(trimmed)}` : base)
  }

  const handleSignOut = async () => {
    await signOutAccount()
    navigate('/')
  }

  return (
    <TooltipProvider delayDuration={150}>
      <SidebarProvider className="bg-[#f3f1e9] text-foreground">
        <Sidebar collapsible="icon" className="border-r-0">
          <SidebarHeader className="px-3 pt-5 pb-3">
            <SidebarMenu>
              <SidebarMenuItem>
                <SidebarMenuButton
                  size="lg"
                  asChild
                  className="hover:bg-sidebar-accent/60 hover:text-white"
                >
                  <Link to="/">
                    <span className="flex size-8 shrink-0 items-center justify-center rounded-full bg-[#c8df71] text-[#214535]">
                      <Leaf className="size-4" />
                    </span>
                    <div className="grid flex-1 text-left leading-tight">
                      <span className="text-lg font-bold tracking-tight text-white">Pasu</span>
                      <span className="text-[10px] tracking-[0.12em] text-sidebar-foreground/70 uppercase">
                        {isAdmin ? 'Owner workspace' : `${account.role} workspace`}
                      </span>
                    </div>
                  </Link>
                </SidebarMenuButton>
              </SidebarMenuItem>
            </SidebarMenu>
          </SidebarHeader>

          <SidebarContent>
            <SidebarGroup>
              <SidebarGroupLabel className="text-[10px] tracking-[0.13em] text-sidebar-foreground/60 uppercase">
                {isAdmin ? 'Administration' : 'Marketplace'}
              </SidebarGroupLabel>
              <SidebarGroupContent>
                <NavItemsList
                  isAdmin={isAdmin}
                  activeAdminTab={activeAdminTab}
                  onSelectAdminTab={onSelectAdminTab ? tab => onSelectAdminTab(tab) : undefined}
                  adminBadges={adminBadges}
                />
              </SidebarGroupContent>
            </SidebarGroup>
          </SidebarContent>

          <SidebarFooter className="border-t border-sidebar-border p-2">
            <SidebarMenu>
              <SidebarMenuItem>
                {isAdmin && onSelectAdminTab ? (
                  <SidebarMenuButton
                    tooltip="Profile settings"
                    isActive={activeAdminTab === 'profile'}
                    onClick={() => onSelectAdminTab('profile')}
                    className="h-9 text-sidebar-foreground/85 hover:bg-sidebar-accent hover:text-white data-[active=true]:bg-sidebar-accent data-[active=true]:text-white"
                  >
                    <CircleUserRound className="size-4" />
                    <span>Profile settings</span>
                  </SidebarMenuButton>
                ) : (
                  <SidebarMenuButton
                    asChild
                    tooltip="Profile settings"
                    isActive={location.pathname === profilePath}
                    className="h-9 text-sidebar-foreground/85 hover:bg-sidebar-accent hover:text-white data-[active=true]:bg-sidebar-accent data-[active=true]:text-white"
                  >
                    <Link to={profilePath}>
                      <CircleUserRound className="size-4" />
                      <span>Profile settings</span>
                    </Link>
                  </SidebarMenuButton>
                )}
              </SidebarMenuItem>
              <SidebarMenuItem>
                <SidebarMenuButton
                  tooltip="Sign out"
                  onClick={handleSignOut}
                  className="h-9 text-sidebar-foreground/85 hover:bg-sidebar-accent hover:text-white"
                >
                  <LogOut className="size-4" />
                  <span>Sign out</span>
                </SidebarMenuButton>
              </SidebarMenuItem>
            </SidebarMenu>
          </SidebarFooter>
          <SidebarRail />
        </Sidebar>

        <SidebarInset className="min-w-0 bg-[#f3f1e9]">
          <header className="sticky top-0 z-10 flex h-16 shrink-0 items-center justify-between gap-4 border-b border-border bg-background/95 px-4 backdrop-blur supports-backdrop-filter:bg-background/80 md:px-8">
            <div className="flex min-w-0 flex-1 items-center gap-3">
              <SidebarTrigger className="text-foreground" />
              <Separator orientation="vertical" className="hidden h-5 sm:block" />
              <form
                className="relative hidden max-w-xs flex-1 items-center sm:flex"
                onSubmit={submitWorkspaceSearch}
              >
                <Search className="pointer-events-none absolute left-3 size-4 text-muted-foreground" />
                <Input
                  value={workspaceQuery}
                  onChange={event => setWorkspaceQuery(event.target.value)}
                  placeholder={isAdmin ? 'Search listings…' : 'Search cattle in marketplace…'}
                  aria-label="Search workspace"
                  className="h-9 border-border/70 bg-card pl-9 text-xs shadow-none"
                />
              </form>
            </div>

            <div className="flex items-center gap-3">
              {isAdmin && onSelectAdminTab ? (
                <Button
                  type="button"
                  variant="ghost"
                  size="icon"
                  aria-label="Notifications"
                  onClick={() => onSelectAdminTab('notifications')}
                  className="relative text-foreground"
                >
                  <Bell className="size-4" />
                  {unreadNotifications > 0 && (
                    <span
                      aria-label={`${unreadNotifications} unread notifications`}
                      className="absolute top-1.5 right-1.5 size-2 rounded-full bg-[#c86d4d] ring-2 ring-background"
                    />
                  )}
                </Button>
              ) : (
                <Button variant="ghost" size="icon" asChild className="relative text-foreground">
                  <Link aria-label="Notifications" to={notificationsPath}>
                    <Bell className="size-4" />
                    {unreadNotifications > 0 && (
                      <span
                        aria-label={`${unreadNotifications} unread notifications`}
                        className="absolute top-1.5 right-1.5 size-2 rounded-full bg-[#c86d4d] ring-2 ring-background"
                      />
                    )}
                  </Link>
                </Button>
              )}

              <Separator orientation="vertical" className="h-5" />

              <DropdownMenu>
                <DropdownMenuTrigger asChild>
                  <Button
                    variant="ghost"
                    className="h-10 gap-2.5 rounded-full px-2 hover:bg-secondary/70"
                  >
                    <Avatar size="default">
                      {account.profileImageUrl && (
                        <AvatarImage src={account.profileImageUrl} alt={account.name} />
                      )}
                      <AvatarFallback className="bg-[#c8df71] text-xs font-bold text-[#214535]">
                        {account.name.slice(0, 1).toUpperCase()}
                      </AvatarFallback>
                    </Avatar>
                    <span className="hidden text-left leading-tight sm:block">
                      <span className="block text-xs font-semibold text-foreground">
                        {account.name}
                      </span>
                      <span className="block text-[10px] text-muted-foreground">
                        {isAdmin ? 'Administrator' : 'Marketplace user'}
                      </span>
                    </span>
                    <ChevronDown className="hidden size-3.5 text-muted-foreground sm:block" />
                  </Button>
                </DropdownMenuTrigger>
                <DropdownMenuContent
                  align="end"
                  className="w-56 border border-border bg-white text-[#17231d] shadow-lg"
                >
                  <DropdownMenuLabel className="font-normal">
                    <div className="flex flex-col space-y-0.5">
                      <p className="text-xs font-semibold text-foreground">{account.name}</p>
                      <p className="truncate text-[11px] text-muted-foreground">
                        {account.email || account.phone}
                      </p>
                    </div>
                  </DropdownMenuLabel>
                  <DropdownMenuSeparator />
                  {isAdmin && onSelectAdminTab ? (
                    <DropdownMenuItem onClick={() => onSelectAdminTab('profile')}>
                      <CircleUserRound className="size-4" /> Profile settings
                    </DropdownMenuItem>
                  ) : (
                    <DropdownMenuItem asChild>
                      <Link to={profilePath}>
                        <CircleUserRound className="size-4" /> Profile settings
                      </Link>
                    </DropdownMenuItem>
                  )}
                  <DropdownMenuItem asChild>
                    <Link to="/marketplace">
                      <ExternalLink className="size-4" /> Public marketplace
                    </Link>
                  </DropdownMenuItem>
                  <DropdownMenuSeparator />
                  <DropdownMenuItem variant="destructive" onClick={handleSignOut}>
                    <LogOut className="size-4" /> Sign out
                  </DropdownMenuItem>
                </DropdownMenuContent>
              </DropdownMenu>
            </div>
          </header>

          <main className="mx-auto w-full max-w-[1250px] flex-1 px-5 py-8 pb-20 md:px-10 md:py-11">
            {account.isSuspended && (
              <Alert
                variant="destructive"
                className="mb-6 border-l-4 border-l-[#c86d4d] bg-[#f8ece6] text-[#8f351e]"
              >
                <ShieldAlert className="size-4" />
                <AlertTitle>Your account is suspended</AlertTitle>
                <AlertDescription className="text-[#8f351e]/90">
                  {account.suspensionReason ||
                    'You cannot publish new listings or submit offers while suspended.'}
                </AlertDescription>
              </Alert>
            )}
            {!isAdmin && !isProfileComplete(account) && (
              <Alert className="mb-7 border-l-4 border-l-[#c8df71] bg-[#e9f0d7] text-[#17231d]">
                <CircleUserRound className="size-4 text-[#214535]" />
                <AlertTitle>Complete your profile to unlock selling</AlertTitle>
                <AlertDescription className="space-y-2.5 text-[#516351]">
                  <span>
                    {completedFields}/5 required details complete. Add your district and city so
                    buyers can trust your listings.
                  </span>
                  <Progress value={completedFields * 20} className="h-1.5 max-w-xs bg-[#d6e1be]" />
                </AlertDescription>
                <AlertAction className="top-1/2 -translate-y-1/2 hidden sm:block">
                  <Button asChild size="sm">
                    <Link to="/dashboard/profile">Complete profile</Link>
                  </Button>
                </AlertAction>
              </Alert>
            )}
            {children}
          </main>
        </SidebarInset>
      </SidebarProvider>
    </TooltipProvider>
  )
}

export function PageHeading({
  eyebrow,
  title,
  action,
  breadcrumbCurrent,
  onBreadcrumbRoot,
}: {
  eyebrow: string
  title: string
  action?: ReactNode
  breadcrumbCurrent?: string
  onBreadcrumbRoot?: () => void
}) {
  const { pathname } = useLocation()
  const admin = pathname.startsWith('/admin')
  const section = pathname
    .replace(/^\/admin\/?/, '')
    .replace(/^\/dashboard\/?/, '')
    .split('/')[0]
  const current =
    breadcrumbCurrent ||
    (section ? section.replace(/-/g, ' ').replace(/^./, letter => letter.toUpperCase()) : 'Overview')

  return (
    <div className="mb-6 flex flex-col items-start justify-between gap-4 sm:flex-row sm:items-end">
      <div className="min-w-0">
        <Breadcrumb className="mb-3">
          <BreadcrumbList className="text-[11px] text-muted-foreground">
            <BreadcrumbItem>
              <BreadcrumbLink asChild>
                <Link to="/">Pasu</Link>
              </BreadcrumbLink>
            </BreadcrumbItem>
            <BreadcrumbSeparator />
            <BreadcrumbItem>
              {onBreadcrumbRoot ? (
                <BreadcrumbLink asChild>
                  <button
                    type="button"
                    onClick={onBreadcrumbRoot}
                    className="hover:text-foreground"
                  >
                    {admin ? 'Admin' : 'Workspace'}
                  </button>
                </BreadcrumbLink>
              ) : (
                <BreadcrumbLink asChild>
                  <Link to={admin ? '/admin' : '/dashboard'}>
                    {admin ? 'Admin' : 'Workspace'}
                  </Link>
                </BreadcrumbLink>
              )}
            </BreadcrumbItem>
            <BreadcrumbSeparator />
            <BreadcrumbItem>
              <BreadcrumbPage className="font-semibold text-[#214535]">{current}</BreadcrumbPage>
            </BreadcrumbItem>
          </BreadcrumbList>
        </Breadcrumb>
        <p className="eyebrow mb-2">{eyebrow}</p>
        <h1 className="m-0 text-3xl leading-none font-medium tracking-[-0.05em] text-foreground md:text-[40px]">
          {title}
        </h1>
      </div>
      {action}
    </div>
  )
}
