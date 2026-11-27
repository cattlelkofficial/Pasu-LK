import { useLocation } from 'react-router-dom'
import type { ReactNode } from 'react'

export function PageTransition({ children }: { children: ReactNode }) {
  const location = useLocation()
  // Both workspaces hold a viewport-fixed sidebar on mobile, and a transformed
  // ancestor would re-anchor that drawer to the page, so workspace shells fade
  // without sliding.
  const isAdminShell =
    location.pathname === '/admin' || location.pathname.startsWith('/admin/')
  const isShell =
    location.pathname === '/dashboard' ||
    location.pathname.startsWith('/dashboard/') ||
    isAdminShell
  const transitionKey = isAdminShell ? 'admin-shell' : location.pathname
  return (
    <div key={transitionKey} className={`page-transition${isShell ? ' page-transition-shell' : ''}`}>
      {children}
    </div>
  )
}
