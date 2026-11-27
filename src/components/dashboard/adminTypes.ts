import {
  BadgeCheck,
  BarChart3,
  ClipboardCheck,
  Flag,
  LayoutDashboard,
  Settings,
  Store,
  Users as UsersIcon,
  type LucideIcon,
} from 'lucide-react'

export type AdminTab =
  | 'overview'
  | 'approvals'
  | 'verifications'
  | 'listings'
  | 'users'
  | 'reports'
  | 'transactions'
  | 'commission'
  | 'notifications'
  | 'profile'

export type AdminTabMeta = {
  tab: AdminTab
  label: string
  shortLabel: string
  breadcrumb: string
  eyebrow: string
  title: string
  icon?: LucideIcon
}

export const ADMIN_PRIMARY_TABS: AdminTabMeta[] = [
  {
    tab: 'overview',
    label: 'Overview',
    shortLabel: 'Overview',
    breadcrumb: 'Overview',
    eyebrow: 'Owner overview',
    title: 'The marketplace at a glance.',
    icon: LayoutDashboard,
  },
  {
    tab: 'approvals',
    label: 'Listing approvals',
    shortLabel: 'Approvals',
    breadcrumb: 'Approvals',
    eyebrow: 'Verification queue',
    title: 'Review with confidence.',
    icon: ClipboardCheck,
  },
  {
    tab: 'verifications',
    label: 'Seller verification',
    shortLabel: 'Verifications',
    breadcrumb: 'Verifications',
    eyebrow: 'Seller verification',
    title: 'Trust, checked in person.',
    icon: BadgeCheck,
  },
  {
    tab: 'listings',
    label: 'Cattle management',
    shortLabel: 'Cattle',
    breadcrumb: 'Listings',
    eyebrow: 'Marketplace management',
    title: 'Keep every listing clear.',
    icon: Store,
  },
  {
    tab: 'users',
    label: 'User management',
    shortLabel: 'Users',
    breadcrumb: 'Users',
    eyebrow: 'Owner workspace',
    title: 'People make the marketplace.',
    icon: UsersIcon,
  },
  {
    tab: 'reports',
    label: 'Reports',
    shortLabel: 'Reports',
    breadcrumb: 'Reports',
    eyebrow: 'Moderation queue',
    title: 'Keep the marketplace trustworthy.',
    icon: Flag,
  },
  {
    tab: 'transactions',
    label: 'Transactions',
    shortLabel: 'Transactions',
    breadcrumb: 'Transactions',
    eyebrow: 'Owner workspace',
    title: 'Monitor every transaction.',
    icon: BarChart3,
  },
  {
    tab: 'commission',
    label: 'Commission & settings',
    shortLabel: 'Settings',
    breadcrumb: 'Commission',
    eyebrow: 'Owner workspace',
    title: 'Keep the model transparent.',
    icon: Settings,
  },
]

export const ADMIN_TAB_META: Record<AdminTab, AdminTabMeta> = {
  ...(Object.fromEntries(ADMIN_PRIMARY_TABS.map(item => [item.tab, item])) as Record<
    AdminTab,
    AdminTabMeta
  >),
  notifications: {
    tab: 'notifications',
    label: 'Notifications',
    shortLabel: 'Notifications',
    breadcrumb: 'Notifications',
    eyebrow: 'Notifications',
    title: 'What needs your attention.',
  },
  profile: {
    tab: 'profile',
    label: 'Profile settings',
    shortLabel: 'Profile',
    breadcrumb: 'Profile',
    eyebrow: 'Account',
    title: 'Keep your details current.',
  },
}

export function resolveAdminTabFromPath(pathname: string): AdminTab {
  if (pathname.includes('approvals')) return 'approvals'
  if (pathname.includes('verifications')) return 'verifications'
  if (pathname.includes('listings')) return 'listings'
  if (pathname.includes('users')) return 'users'
  if (pathname.includes('reports')) return 'reports'
  if (pathname.includes('transactions')) return 'transactions'
  if (pathname.includes('commission')) return 'commission'
  if (pathname.includes('notifications')) return 'notifications'
  if (pathname.includes('profile')) return 'profile'
  return 'overview'
}
