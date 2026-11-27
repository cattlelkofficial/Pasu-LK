import {
  BrowserRouter,
  Link,
  Navigate,
  Route,
  Routes,
  useLocation,
  useNavigate,
  useParams,
  useSearchParams,
} from 'react-router-dom'
import { Component, Suspense, lazy, useCallback, useEffect, useMemo, useRef, useState } from 'react'
import type { ErrorInfo, FormEvent, ReactNode } from 'react'
import { AnimatePresence, MotionConfig, motion } from 'framer-motion'
import {
  ArrowUpRight,
  BadgeCheck,
  ChevronDown,
  ChevronLeft,
  CircleUserRound,
  Copy,
  Eye,
  EyeOff,
  Flag,
  HandCoins,
  Heart,
  Leaf,
  Menu,
  MessageCircle,
  Search,
  ShieldCheck,
  SlidersHorizontal,
  X,
} from 'lucide-react'
import './App.css'
import {
  cattle,
  commonBreeds,
  districts,
  formatAge,
  formatLkr,
  photoCredits,
  type Cattle,
} from './data'
import {
  saveAccount,
  sendPasswordReset,
  signOutAccount,
  syncSupabaseAccount,
  updatePassword,
  useAccount,
  useAccountState,
} from './auth'
import { supabase } from './lib/supabase'

const Dashboard = lazy(() =>
  import('./Dashboard').then(module => ({ default: module.Dashboard })),
)
import {
  fetchApprovedCattle,
  fetchCattleById,
  fetchPlatformSetting,
  fetchSellerContact,
  reportListing,
  searchApprovedCattle,
  type CattleDetail,
} from './services/cattle'
import { createListingOffer } from './services/dashboard'
import { PageTransition } from './components/PageTransition'
import { SearchableDropdown } from './components/FormControls'
import { ReasonDialog } from './components/ReasonDialog'
import { Badge } from './components/lightswind/badge'
import { Card } from './components/lightswind/card'
import { Button } from './components/lightswind/button'
import { Alert, AlertDescription, AlertTitle } from './components/lightswind/alert'
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from './components/lightswind/dialog'
import { Toaster } from './components/lightswind/toaster'
import { Tooltip } from './components/lightswind/tooltip'
import { ListingSkeletonGrid, MarketPagination } from './components/MarketplaceParts'
import { useSavedListings } from './hooks/useSavedListings'
import { SavedListingsProvider } from './components/SavedListingsProvider'
import { notify } from './lib/notify'

const isUUID = (value: string) =>
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(value)

function Logo() {
  return (
    <Link to="/" className="logo" aria-label="Pasu home">
      <span className="logo-mark">
        <Leaf size={17} strokeWidth={2.5} />
      </span>
      <span>Pasu</span>
    </Link>
  )
}

function Navbar() {
  const [open, setOpen] = useState(false)
  const location = useLocation()
  const navigate = useNavigate()
  const account = useAccount()
  const workspacePath = account?.role === 'admin' ? '/admin' : '/dashboard'
  const closeMenu = () => setOpen(false)

  return (
    <header className="nav-wrap">
      <nav className="nav container">
        <Logo />
        <div className={`nav-links ${open ? 'is-open' : ''}`}>
          <Link
            className={location.pathname === '/' ? 'active' : ''}
            to="/"
            onClick={closeMenu}
          >
            Home
          </Link>
          <Link
            className={
              location.pathname.startsWith('/marketplace') || location.pathname.startsWith('/browse')
                ? 'active'
                : ''
            }
            to="/marketplace"
            onClick={closeMenu}
          >
            Browse cattle
          </Link>
          <Link
            className={location.pathname === '/how-it-works' ? 'active' : ''}
            to="/how-it-works"
            onClick={closeMenu}
          >
            How it works
          </Link>
          <Link
            className={location.pathname === '/about' ? 'active' : ''}
            to="/about"
            onClick={closeMenu}
          >
            About
          </Link>
          <div className="nav-mobile-actions">
            {account ? (
              <>
                <Link to={workspacePath} className="button button-dark" onClick={closeMenu}>
                  Open dashboard
                </Link>
                <button
                  type="button"
                  className="button button-light"
                  onClick={async () => {
                    closeMenu()
                    await signOutAccount()
                    navigate('/')
                  }}
                >
                  Sign out
                </button>
              </>
            ) : (
              <>
                <Link to="/login" className="button button-light" onClick={closeMenu}>
                  Log in
                </Link>
                <Link to="/register" className="button button-dark" onClick={closeMenu}>
                  Register
                </Link>
              </>
            )}
          </div>
        </div>
        <div className="nav-actions">
          {account ? (
            <Link to={workspacePath} className="nav-login">
              My workspace
            </Link>
          ) : (
            <Link to="/login" className="nav-login">
              Log in
            </Link>
          )}
          <Link to={account ? workspacePath : '/register'} className="button button-dark">
            {account ? 'Open dashboard' : 'Register'}
          </Link>
        </div>
        <button
          type="button"
          className="icon-button mobile-menu"
          onClick={() => setOpen(previous => !previous)}
          aria-label="Toggle menu"
          aria-expanded={open}
        >
          {open ? <X size={21} /> : <Menu size={21} />}
        </button>
      </nav>
      {account?.isSuspended && (
        <div className="suspended-banner" role="alert">
          <div className="container">
            <strong>Your account is currently suspended.</strong>{' '}
            <span>
              {account.suspensionReason || 'Contact Pasu support for assistance.'}
            </span>
          </div>
        </div>
      )}
    </header>
  )
}

const COPYRIGHT_YEAR = new Date().getFullYear()

function Footer() {
  const [supportEmail, setSupportEmail] = useState('hello@pasu.lk')
  useEffect(() => {
    let active = true
    fetchPlatformSetting<string>('support_email')
      .then(email => {
        if (active && typeof email === 'string' && email.includes('@')) {
          setSupportEmail(email)
        }
      })
      .catch(() => undefined)
    return () => {
      active = false
    }
  }, [])

  return (
    <footer className="footer">
      <div className="container footer-grid">
        <div>
          <Logo />
          <p className="footer-copy">
            A clearer way to find the right cattle
            <br />
            for your dairy business.
          </p>
          <span className="footer-note">Made for Sri Lankan farmers</span>
        </div>
        <div>
          <p className="footer-heading">Explore</p>
          <Link to="/marketplace">Browse cattle</Link>
          <Link to="/how-it-works">How it works</Link>
          <Link to="/about">About Pasu</Link>
        </div>
        <div>
          <p className="footer-heading">For your peace of mind</p>
          <Link to="/privacy">Privacy policy</Link>
          <Link to="/terms">Terms &amp; conditions</Link>
          <Link to="/credits">Photo credits</Link>
          <Link to="/contact">Contact us</Link>
        </div>
        <div className="footer-contact">
          <p className="footer-heading">Have a question?</p>
          <p>
            We’re here on weekdays,
            <br />
            8.30am–5.30pm.
          </p>
          <a href={`mailto:${supportEmail}`}>
            {supportEmail} <ArrowUpRight size={14} />
          </a>
        </div>
      </div>
      <div className="container footer-bottom">
        <span>© {COPYRIGHT_YEAR} Pasu Marketplace</span>
        <span>Colombo · Sri Lanka</span>
      </div>
    </footer>
  )
}

function TrustStrip() {
  return (
    <div className="trust-strip">
      <div className="container trust-items">
        <div>
          <ShieldCheck size={20} />
          <span>
            <b>Verified listings</b>
            <small>Every detail checked</small>
          </span>
        </div>
        <div>
          <MessageCircle size={20} />
          <span>
            <b>Talk directly</b>
            <small>No middlemen, no runaround</small>
          </span>
        </div>
        <div>
          <Leaf size={20} />
          <span>
            <b>Built for dairy</b>
            <small>Information that matters</small>
          </span>
        </div>
      </div>
    </div>
  )
}

function CattleCard({ cow }: { cow: Cattle }) {
  const { isSaved, toggleSaved } = useSavedListings()
  const saved = isSaved(cow.id)

  return (
    <Card className="cattle-card" hoverable={false} bordered={false}>
      <Link to={`/cattle/${cow.id}`} className="card-image-wrap">
        {cow.image ? (
          <img src={cow.image} alt={cow.title} loading="lazy" />
        ) : (
          <span className="card-image-placeholder">
            <Leaf size={26} />
            <small>Photos coming soon</small>
          </span>
        )}
        {cow.sellerVerified && (
          <Badge className="verified-badge" variant="unstyled" size="unstyled" shape="unstyled">
            <BadgeCheck size={14} /> Verified
          </Badge>
        )}
      </Link>
      <Tooltip asChild content={saved ? 'Remove from saved' : 'Save this listing'} side="left">
        <motion.button
          type="button"
          whileTap={{ scale: 0.84 }}
          animate={saved ? { scale: [1, 1.28, 1] } : { scale: 1 }}
          transition={{ duration: 0.28 }}
          className={`save-button ${saved ? 'saved' : ''}`}
          onClick={() => {
            void toggleSaved(cow)
          }}
          aria-label={saved ? 'Remove from saved' : 'Save listing'}
          aria-pressed={saved}
        >
          <Heart size={18} fill={saved ? 'currentColor' : 'none'} />
        </motion.button>
      </Tooltip>
      <div className="card-content">
        <div className="card-location">
          {cow.district} · {cow.city}
        </div>
        <Link to={`/cattle/${cow.id}`}>
          <h3>{cow.title}</h3>
        </Link>
        <div className="card-specs">
          <span>{cow.breed}</span>
          <span>{cow.gender}</span>
          <span>{formatAge(cow.age, cow.ageMonths)}</span>
        </div>
        <div className="card-footer">
          <div>
            <span className="milk-yield">{cow.dailyYield}L</span>
            <small>daily milk</small>
          </div>
          <strong>{formatLkr(cow.price)}</strong>
        </div>
      </div>
    </Card>
  )
}

function Home() {
  const navigate = useNavigate()
  const account = useAccount()
  const [search, setSearch] = useState('')
  const [featured, setFeatured] = useState<Cattle[] | null>(() => (supabase ? null : cattle.slice(0, 3)))
  const [featuredError, setFeaturedError] = useState('')

  useEffect(() => {
    if (!supabase) return
    let active = true
    fetchApprovedCattle()
      .then(rows => {
        if (active) setFeatured((rows ?? cattle).slice(0, 3))
      })
      .catch(reason => {
        if (active) {
          setFeatured([])
          setFeaturedError(
            reason instanceof Error ? reason.message : 'Featured cattle could not be loaded.',
          )
        }
      })
    return () => {
      active = false
    }
  }, [])

  const heroImage = featured?.[0]?.image || '/cattle/jersey-close.jpg'
  const heroTitle = featured?.[0]?.title || 'Sri Lankan dairy cattle'
  const sellPath = account ? (account.role === 'admin' ? '/admin' : '/dashboard/add-listing') : '/register'

  return (
    <>
      <Navbar />
      <main>
        <section className="hero">
          <div className="container hero-grid">
            <div className="hero-copy">
              <p className="eyebrow">
                <span className="eyebrow-dot" /> Sri Lanka’s cattle marketplace
              </p>
              <h1>
                Find the right cattle.
                <br />
                <em>Grow your dairy.</em>
              </h1>
              <p className="hero-lede">
                Discover quality dairy cattle across Sri Lanka. Compare clearly, connect directly
                with farmers, and make your next good decision.
              </p>
              <form
                className="hero-search"
                onSubmit={event => {
                  event.preventDefault()
                  navigate(`/marketplace${search.trim() ? `?q=${encodeURIComponent(search.trim())}` : ''}`)
                }}
              >
                <Search size={18} />
                <input
                  value={search}
                  onChange={event => setSearch(event.target.value)}
                  placeholder="Search by breed, district or name"
                  aria-label="Search cattle by breed, district or name"
                />
                <button type="submit" aria-label="Search cattle">
                  <ArrowUpRight size={17} />
                </button>
              </form>
              <div className="hero-actions">
                <Link className="button button-accent" to="/marketplace">
                  Browse cattle <ArrowUpRight size={17} />
                </Link>
                <Link className="text-link" to={sellPath}>
                  Sell your cattle <ArrowUpRight size={16} />
                </Link>
              </div>
              <div className="hero-proof">
                <div className="avatar-stack">
                  <span>R</span>
                  <span>M</span>
                  <span>S</span>
                </div>
                <span>
                  <b>1,200+ farmers</b>
                  <small>already finding better matches</small>
                </span>
              </div>
            </div>
            <div className="hero-visual">
              <img src={heroImage} alt={heroTitle} />
              <div className="hero-note">
                <span className="note-line" />
                <span>
                  <b>Selected with care</b>
                  <small>
                    {featured && featured.length > 0
                      ? 'Verified listings from Pasu'
                      : 'Direct from Sri Lankan dairy farms'}
                  </small>
                </span>
              </div>
              <div className="hero-stamp">
                <span>PA</span>
                <small>SU</small>
              </div>
            </div>
          </div>
        </section>

        <TrustStrip />

        <section className="section">
          <div className="container">
            <div className="section-head">
              <div>
                <p className="eyebrow">A good place to start</p>
                <h2>
                  Find your next
                  <br />
                  <em>best herd member.</em>
                </h2>
              </div>
              <Link className="text-link" to="/marketplace">
                See all cattle <ArrowUpRight size={16} />
              </Link>
            </div>
            {featured === null ? (
              <ListingSkeletonGrid count={3} />
            ) : featured.length ? (
              <div className="cattle-grid">
                {featured.map(cow => (
                  <CattleCard key={cow.id} cow={cow} />
                ))}
              </div>
            ) : (
              <div className="empty-state">
                <Leaf size={28} />
                <h3>{featuredError ? 'Listings temporarily unavailable' : 'No approved cattle yet'}</h3>
                <p>
                  {featuredError ||
                    'New cattle listings will appear here as soon as they are submitted and approved.'}
                </p>
                <div className="empty-state-actions">
                  <Link className="button button-dark" to={sellPath}>
                    List your cattle
                  </Link>
                  <Link className="button button-light" to="/marketplace">
                    Browse marketplace
                  </Link>
                </div>
              </div>
            )}
          </div>
        </section>

        <section className="district-section">
          <div className="container district-grid">
            <div>
              <p className="eyebrow">From farm to farm</p>
              <h2>
                Good cattle,
                <br />
                <em>close to home.</em>
              </h2>
              <p className="body-copy">
                Pasu brings together farmers and buyers from every corner of the island, so you can
                find cattle that fit your land, your climate, and your plans.
              </p>
              <Link className="text-link" to="/marketplace">
                Explore by district <ArrowUpRight size={16} />
              </Link>
            </div>
            <div className="district-list">
              {['Kurunegala', 'Kandy', 'Nuwara Eliya', 'Anuradhapura', 'Matale', 'Badulla'].map(
                (district, index) => (
                  <Link
                    to={`/marketplace?district=${encodeURIComponent(district)}`}
                    key={district}
                  >
                    <span>0{index + 1}</span>
                    <b>{district}</b>
                    <ArrowUpRight size={16} />
                  </Link>
                ),
              )}
            </div>
          </div>
        </section>

        <section className="how-section">
          <div className="container">
            <div className="section-head">
              <div>
                <p className="eyebrow">A better way to buy</p>
                <h2>
                  From looking
                  <br />
                  <em>to knowing.</em>
                </h2>
              </div>
              <p className="body-copy">
                The details are here, the seller is one click away,
                <br />
                and the decision stays yours.
              </p>
            </div>
            <div className="steps">
              <div>
                <span>01</span>
                <h3>Discover</h3>
                <p>Search verified cattle by the things that matter to your farm.</p>
              </div>
              <div>
                <span>02</span>
                <h3>Compare</h3>
                <p>See health, yield, age and price side by side.</p>
              </div>
              <div>
                <span>03</span>
                <h3>Connect</h3>
                <p>Message the farmer privately inside Pasu with zero middlemen.</p>
              </div>
              <div>
                <span>04</span>
                <h3>Decide</h3>
                <p>Arrange an inspection, submit an offer, and make it your own.</p>
              </div>
            </div>
          </div>
        </section>
      </main>
      <Footer />
    </>
  )
}

type MarketFilters = {
  query: string
  district: string
  breed: string
  gender: string
  minPrice: string
  maxPrice: string
  minYield: string
  maxAge: string
}

function filtersFromSearchParams(params: URLSearchParams): MarketFilters {
  return {
    query: params.get('q') || '',
    district: params.get('district') || '',
    breed: params.get('breed') || '',
    gender: params.get('gender') || '',
    minPrice: params.get('minPrice') || '',
    maxPrice: params.get('maxPrice') || '',
    minYield: params.get('minYield') || '',
    maxAge: params.get('maxAge') || '',
  }
}

function numberOrUndefined(value: string) {
  const parsed = Number(value)
  return value.trim() !== '' && Number.isFinite(parsed) ? parsed : undefined
}

function matchesMarketFilters(cow: Cattle, filters: MarketFilters) {
  const query = filters.query.trim().toLowerCase()
  if (
    query &&
    !`${cow.title} ${cow.breed} ${cow.city} ${cow.district}`.toLowerCase().includes(query)
  ) {
    return false
  }
  if (filters.district && cow.district !== filters.district) return false
  if (filters.breed && cow.breed !== filters.breed) return false
  if (filters.gender && cow.gender !== filters.gender) return false
  if (filters.minPrice && cow.price < Number(filters.minPrice)) return false
  if (filters.maxPrice && cow.price > Number(filters.maxPrice)) return false
  if (filters.minYield && cow.dailyYield < Number(filters.minYield)) return false
  if (filters.maxAge && cow.age > Number(filters.maxAge)) return false
  return true
}

function marketFilterChips(filters: MarketFilters) {
  const chips: { key: keyof MarketFilters; label: string }[] = []
  if (filters.query.trim()) chips.push({ key: 'query', label: `Search: ${filters.query.trim()}` })
  if (filters.district) chips.push({ key: 'district', label: filters.district })
  if (filters.breed) chips.push({ key: 'breed', label: filters.breed })
  if (filters.gender) chips.push({ key: 'gender', label: filters.gender })
  if (filters.minPrice) chips.push({ key: 'minPrice', label: `From ${formatLkr(Number(filters.minPrice))}` })
  if (filters.maxPrice) chips.push({ key: 'maxPrice', label: `Up to ${formatLkr(Number(filters.maxPrice))}` })
  if (filters.minYield) chips.push({ key: 'minYield', label: `${filters.minYield}L+ milk a day` })
  if (filters.maxAge) chips.push({ key: 'maxAge', label: `Up to ${filters.maxAge} years` })
  return chips
}

function FilterBar({
  filters,
  setFilter,
  breedOptions,
  panelOpen,
  setPanelOpen,
  onSearch,
  onClear,
}: {
  filters: MarketFilters
  setFilter: (key: keyof MarketFilters, value: string) => void
  breedOptions: string[]
  panelOpen: boolean
  setPanelOpen: (open: boolean) => void
  onSearch: () => void
  onClear: () => void
}) {
  const chips = marketFilterChips(filters)
  return (
    <Card className="market-filter-card" bordered>
      <form
        className="filter-bar"
        onSubmit={event => {
          event.preventDefault()
          onSearch()
        }}
      >
        <div className="search-field">
          <Search size={19} />
          <input
            value={filters.query}
            onChange={event => setFilter('query', event.target.value)}
            placeholder="What are you looking for?"
            aria-label="Search cattle"
          />
        </div>
        <SearchableDropdown
          placeholder="District"
          value={filters.district}
          options={districts}
          onChange={value => setFilter('district', value === filters.district ? '' : value)}
        />
        <SearchableDropdown
          placeholder="Breed"
          value={filters.breed}
          options={breedOptions}
          onChange={value => setFilter('breed', value === filters.breed ? '' : value)}
        />
        <Button type="submit" variant="unstyled" size="unstyled" className="button button-dark filter-search">
          Search
        </Button>
        <Button
          type="button"
          variant="unstyled"
          size="unstyled"
          className="filter-button"
          onClick={() => setPanelOpen(!panelOpen)}
          aria-expanded={panelOpen}
        >
          <SlidersHorizontal size={17} /> Filters{chips.length ? ` (${chips.length})` : ''}
        </Button>
      </form>
      <AnimatePresence initial={false}>
        {panelOpen && (
          <motion.div
            key="filter-panel"
            initial={{ opacity: 0, height: 0 }}
            animate={{ opacity: 1, height: 'auto' }}
            exit={{ opacity: 0, height: 0 }}
            transition={{ duration: 0.24, ease: [0.22, 0.68, 0.32, 1] }}
            style={{ overflow: 'hidden' }}
            className="filter-panel"
          >
            <label>
              Minimum price (LKR)
              <input
                type="number"
                min="0"
                inputMode="numeric"
                value={filters.minPrice}
                onChange={event => setFilter('minPrice', event.target.value)}
                placeholder="Any"
              />
            </label>
            <label>
              Maximum price (LKR)
              <input
                type="number"
                min="0"
                inputMode="numeric"
                value={filters.maxPrice}
                onChange={event => setFilter('maxPrice', event.target.value)}
                placeholder="Any"
              />
            </label>
            <label>
              Milk a day (litres)
              <input
                type="number"
                min="0"
                step="0.5"
                inputMode="decimal"
                value={filters.minYield}
                onChange={event => setFilter('minYield', event.target.value)}
                placeholder="Any"
              />
            </label>
            <label>
              Oldest age (years)
              <input
                type="number"
                min="0"
                inputMode="numeric"
                value={filters.maxAge}
                onChange={event => setFilter('maxAge', event.target.value)}
                placeholder="Any"
              />
            </label>
            <label>
              Gender
              <select
                value={filters.gender}
                onChange={event => setFilter('gender', event.target.value)}
              >
                <option value="">Any</option>
                <option value="Female">Female</option>
                <option value="Male">Male</option>
              </select>
            </label>
            <div className="filter-panel-actions">
              <button type="button" className="text-link" onClick={onClear}>
                Clear all
              </button>
              <Button
                type="button"
                variant="unstyled"
                size="unstyled"
                className="button button-light"
                onClick={() => setPanelOpen(false)}
              >
                Done
              </Button>
            </div>
          </motion.div>
        )}
      </AnimatePresence>
      <AnimatePresence>
        {chips.length > 0 && (
          <motion.div
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            transition={{ duration: 0.16 }}
            className="filter-chips"
          >
            <AnimatePresence>
              {chips.map(chip => (
                <motion.span
                  layout
                  initial={{ opacity: 0, scale: 0.88 }}
                  animate={{ opacity: 1, scale: 1 }}
                  exit={{ opacity: 0, scale: 0.85 }}
                  transition={{ duration: 0.16 }}
                  className="filter-chip"
                  key={chip.key}
                >
                  {chip.label}
                  <button
                    type="button"
                    aria-label={`Remove ${chip.label}`}
                    onClick={() => setFilter(chip.key, '')}
                  >
                    <X size={12} />
                  </button>
                </motion.span>
              ))}
            </AnimatePresence>
            <button type="button" className="filter-clear" onClick={onClear}>
              Clear all filters
            </button>
          </motion.div>
        )}
      </AnimatePresence>
    </Card>
  )
}

function SortDropdown({
  value,
  onChange,
}: {
  value: string
  onChange: (next: string) => void
}) {
  const [open, setOpen] = useState(false)
  const rootRef = useRef<HTMLDivElement>(null)
  const options = [
    { value: 'newest', label: 'Newest first' },
    { value: 'price-low', label: 'Lowest price' },
    { value: 'price-high', label: 'Highest price' },
    { value: 'milk', label: 'Highest milk yield' },
  ]
  const currentLabel = options.find(item => item.value === value)?.label || 'Newest first'

  useEffect(() => {
    if (!open) return
    const close = (event: MouseEvent) => {
      if (!rootRef.current?.contains(event.target as Node)) setOpen(false)
    }
    document.addEventListener('mousedown', close)
    return () => document.removeEventListener('mousedown', close)
  }, [open])

  return (
    <div ref={rootRef} className="sort-dropdown">
      <button
        type="button"
        className="sort-trigger"
        aria-expanded={open}
        aria-haspopup="listbox"
        onClick={() => setOpen(prev => !prev)}
      >
        <span>Sort by</span>
        <b>{currentLabel}</b>
        <ChevronDown size={15} className={`dropdown-chevron ${open ? 'is-open' : ''}`} />
      </button>
      <AnimatePresence>
        {open && (
          <motion.div
            initial={{ opacity: 0, y: -6, scale: 0.97 }}
            animate={{ opacity: 1, y: 0, scale: 1 }}
            exit={{ opacity: 0, y: -6, scale: 0.97 }}
            transition={{ duration: 0.16, ease: [0.22, 0.68, 0.32, 1] }}
            className="sort-menu"
            role="listbox"
            aria-label="Sort cattle"
          >
            {options.map(option => (
              <button
                type="button"
                key={option.value}
                role="option"
                aria-selected={option.value === value}
                className={option.value === value ? 'active' : ''}
                onClick={() => {
                  onChange(option.value)
                  setOpen(false)
                }}
              >
                {option.label}
              </button>
            ))}
          </motion.div>
        )}
      </AnimatePresence>
    </div>
  )
}

function Marketplace() {
  const account = useAccount()
  const [searchParams, setSearchParams] = useSearchParams()
  const urlFilters = useMemo(() => filtersFromSearchParams(searchParams), [searchParams])
  const [prevUrlQuery, setPrevUrlQuery] = useState(urlFilters.query)
  const [draftQuery, setDraftQuery] = useState(urlFilters.query)
  const [panelOpen, setPanelOpen] = useState(false)
  const [remoteCatalog, setRemoteCatalog] = useState<Cattle[] | null>(null)
  const [catalogError, setCatalogError] = useState('')
  const [refreshing, setRefreshing] = useState(false)
  const [sort, setSort] = useState(() => searchParams.get('sort') || 'newest')
  const [page, setPage] = useState(() => Math.max(1, Number(searchParams.get('page') || 1)))

  if (prevUrlQuery !== urlFilters.query) {
    setPrevUrlQuery(urlFilters.query)
    setDraftQuery(urlFilters.query)
  }

  const syncQueryParam = useCallback(
    (nextFilters: MarketFilters, nextPage = 1, nextSort = sort) => {
      const next = new URLSearchParams()
      if (nextFilters.query.trim()) next.set('q', nextFilters.query.trim())
      if (nextFilters.district) next.set('district', nextFilters.district)
      if (nextFilters.breed) next.set('breed', nextFilters.breed)
      if (nextFilters.gender) next.set('gender', nextFilters.gender)
      if (nextFilters.minPrice) next.set('minPrice', nextFilters.minPrice)
      if (nextFilters.maxPrice) next.set('maxPrice', nextFilters.maxPrice)
      if (nextFilters.minYield) next.set('minYield', nextFilters.minYield)
      if (nextFilters.maxAge) next.set('maxAge', nextFilters.maxAge)
      if (nextSort !== 'newest') next.set('sort', nextSort)
      if (nextPage > 1) next.set('page', String(nextPage))
      setSearchParams(next, { replace: true })
    },
    [setSearchParams, sort],
  )

  useEffect(() => {
    const trimmedDraft = draftQuery.trim()
    if (trimmedDraft === urlFilters.query.trim()) return
    const timer = setTimeout(() => {
      syncQueryParam({ ...urlFilters, query: trimmedDraft }, 1, sort)
      setPage(1)
    }, 300)
    return () => clearTimeout(timer)
  }, [draftQuery, sort, syncQueryParam, urlFilters])

  const setFilter = (key: keyof MarketFilters, value: string) => {
    if (key === 'query') {
      setDraftQuery(value)
      return
    }
    const next = { ...urlFilters, query: draftQuery, [key]: value }
    setPage(1)
    syncQueryParam(next, 1, sort)
  }

  const runSearch = () => {
    const next = { ...urlFilters, query: draftQuery }
    setPage(1)
    setPanelOpen(false)
    syncQueryParam(next, 1, sort)
  }

  const clearAll = () => {
    setDraftQuery('')
    setPage(1)
    setPanelOpen(false)
    setSearchParams({}, { replace: true })
  }

  useEffect(() => {
    if (!supabase) return
    let active = true
    Promise.resolve().then(() => {
      if (active) setRefreshing(true)
    })
    searchApprovedCattle({
      query: urlFilters.query.trim() || undefined,
      district: urlFilters.district || undefined,
      breed: urlFilters.breed || undefined,
      gender: urlFilters.gender || undefined,
      minPrice: numberOrUndefined(urlFilters.minPrice),
      maxPrice: numberOrUndefined(urlFilters.maxPrice),
      minYield: numberOrUndefined(urlFilters.minYield),
      maxAgeMonths: urlFilters.maxAge ? Number(urlFilters.maxAge) * 12 : undefined,
    })
      .then(rows => {
        if (!active) return
        setRemoteCatalog(rows || [])
        setCatalogError('')
      })
      .catch(() => {
        if (!active) return
        setRemoteCatalog(previous => previous ?? [])
        setCatalogError('Search is temporarily unavailable. Your last results are still shown.')
      })
      .finally(() => {
        if (active) setRefreshing(false)
      })
    return () => {
      active = false
    }
  }, [urlFilters])

  const catalog = useMemo(
    () => (supabase ? remoteCatalog : cattle.filter(cow => matchesMarketFilters(cow, urlFilters))),
    [remoteCatalog, urlFilters],
  )

  const filtersWithDraft = useMemo(
    () => ({ ...urlFilters, query: draftQuery }),
    [draftQuery, urlFilters],
  )
  const breedOptions = useMemo(
    () =>
      [
        ...new Set([
          ...commonBreeds,
          ...cattle.map(cow => cow.breed),
          ...(catalog || []).map(cow => cow.breed),
        ]),
      ].sort(),
    [catalog],
  )
  const sorted = useMemo(
    () =>
      [...(catalog || [])].sort((a, b) =>
        sort === 'price-low'
          ? a.price - b.price
          : sort === 'price-high'
            ? b.price - a.price
            : sort === 'milk'
              ? b.dailyYield - a.dailyYield
              : 0,
      ),
    [catalog, sort],
  )
  const pageSize = 6
  const pageCount = Math.max(1, Math.ceil(sorted.length / pageSize))
  const safePage = Math.min(pageCount, Math.max(1, page))
  const goToPage = (nextPage: number) => {
    const clamped = Math.min(pageCount, Math.max(1, nextPage))
    setPage(clamped)
    syncQueryParam(urlFilters, clamped, sort)
    window.scrollTo({ top: 0, behavior: 'smooth' })
  }
  const shown = sorted.slice((safePage - 1) * pageSize, safePage * pageSize)
  const rangeLabel = sorted.length
    ? `${(safePage - 1) * pageSize + 1}–${Math.min(safePage * pageSize, sorted.length)}`
    : '0'
  const chips = marketFilterChips(urlFilters)
  const loading = catalog === null

  return (
    <>
      <Navbar />
      <main className="marketplace-page">
        <div className="container">
          <div className="market-hero">
            <div>
              <p className="eyebrow">The Pasu marketplace</p>
              <h1>
                Explore cattle.
                <br />
                <em>Find your next one.</em>
              </h1>
            </div>
            <p className="market-intro">
              Every approved listing in one place. Search by district, breed, price, age or daily
              milk yield, then message the farmer directly inside Pasu.
            </p>
          </div>
          {catalogError && (
            <Alert className="catalog-alert">
              <AlertTitle>Search is temporarily unavailable</AlertTitle>
              <AlertDescription>{catalogError}</AlertDescription>
            </Alert>
          )}
          <FilterBar
            filters={filtersWithDraft}
            setFilter={setFilter}
            breedOptions={breedOptions}
            panelOpen={panelOpen}
            setPanelOpen={setPanelOpen}
            onSearch={runSearch}
            onClear={clearAll}
          />
          <div className="results-head" aria-busy={refreshing}>
            <span>
              {loading ? (
                'Loading approved cattle…'
              ) : (
                <>
                  <b>{rangeLabel}</b> of {sorted.length} cattle shown
                  {chips.length ? '' : ' across all districts and breeds'}
                  {refreshing && <em className="results-refreshing">Updating…</em>}
                </>
              )}
            </span>
            <SortDropdown
              value={sort}
              onChange={nextSort => {
                setSort(nextSort)
                setPage(1)
                syncQueryParam(urlFilters, 1, nextSort)
              }}
            />
          </div>
          {loading ? (
            <ListingSkeletonGrid />
          ) : sorted.length ? (
            <>
              <div className="cattle-grid marketplace-grid">
                {shown.map(cow => (
                  <CattleCard key={cow.id} cow={cow} />
                ))}
              </div>
              <MarketPagination page={safePage} pageCount={pageCount} onPage={goToPage} />
            </>
          ) : (
            <Card className="empty-state marketplace-empty" bordered>
              <Badge
                className="badge"
                variant="unstyled"
                size="unstyled"
                shape="unstyled"
                withDot
                dotColor="#c86d4d"
              >
                Live catalog
              </Badge>
              <Search size={28} />
              <h3>{chips.length ? 'No cattle match these filters' : 'No approved cattle yet'}</h3>
              <p>
                {chips.length
                  ? 'Try removing a filter or widening your price and milk range.'
                  : 'Approved listings will appear here after an administrator checks the details.'}
              </p>
              <div className="empty-state-actions">
                {chips.length ? (
                  <Button
                    variant="unstyled"
                    size="unstyled"
                    className="button button-light"
                    onClick={clearAll}
                  >
                    Clear filters
                  </Button>
                ) : (
                  <Link
                    to={account ? (account.role === 'admin' ? '/admin' : '/dashboard/add-listing') : '/register'}
                    className="button button-dark"
                  >
                    List your cattle
                  </Link>
                )}
              </div>
            </Card>
          )}
        </div>
      </main>
      <Footer />
    </>
  )
}

function Detail() {
  const { id } = useParams()
  const navigate = useNavigate()
  const account = useAccount()
  const { isSaved, toggleSaved } = useSavedListings()
  const [cow, setCow] = useState<CattleDetail | null>(null)
  const [loading, setLoading] = useState(true)
  const [activePhotoIndex, setActivePhotoIndex] = useState(0)
  const [contact, setContact] = useState<{ name: string; phone: string } | null>(null)
  const [error, setError] = useState('')
  const [offerOpen, setOfferOpen] = useState(false)
  const [offerAmount, setOfferAmount] = useState('')
  const [offerBusy, setOfferBusy] = useState(false)
  const [reportOpen, setReportOpen] = useState(false)
  const [reportBusy, setReportBusy] = useState(false)

  useEffect(() => {
    let active = true
    fetchCattleById(id || '')
      .then(result => {
        if (!active) return
        setCow(result)
        setActivePhotoIndex(0)
        if (result) setOfferAmount(String(result.price))
      })
      .catch(reason => {
        if (active) {
          setError(reason instanceof Error ? reason.message : 'This listing could not be loaded.')
        }
      })
      .finally(() => {
        if (active) setLoading(false)
      })
    return () => {
      active = false
    }
  }, [id])

  useEffect(() => {
    if (!supabase || !id) return
    let active = true
    fetchSellerContact(id)
      .then(row => {
        if (active) setContact(row)
      })
      .catch(() => {
        if (active) setContact(null)
      })
    return () => {
      active = false
    }
  }, [id, account?.id])

  if (loading) {
    return (
      <>
        <Navbar />
        <main className="detail-page">
          <div className="container">
            <div className="dashboard-loading">Loading cattle details…</div>
          </div>
        </main>
        <Footer />
      </>
    )
  }

  if (!cow) {
    return (
      <>
        <Navbar />
        <main className="simple-page">
          <div className="container">
            <p className="eyebrow">Cattle details</p>
            <h1>{error || 'Listing not found'}</h1>
            <p className="body-copy">This listing may no longer be approved or available.</p>
            <Link className="button button-dark" to="/marketplace">
              Browse cattle
            </Link>
          </div>
        </main>
        <Footer />
      </>
    )
  }

  const galleryImages =
    cow.images && cow.images.length > 0 ? cow.images : cow.image ? [cow.image] : []
  const currentImage = galleryImages[activePhotoIndex] || galleryImages[0] || ''
  const saved = isSaved(cow.id)
  const isOwner = Boolean(account?.id && cow.sellerId && account.id === cow.sellerId)
  const isAdmin = account?.role === 'admin'
  const isApproved = !cow.listingStatus || cow.listingStatus === 'approved'
  const canMakeOffer = Boolean(supabase && isUUID(cow.id) && !isOwner && !isAdmin && isApproved)

  const submitOffer = async (event: FormEvent) => {
    event.preventDefault()
    if (!cow.sellerId) return
    const parsed = Number(offerAmount)
    if (!Number.isFinite(parsed) || parsed <= 0) {
      notify('Enter a valid amount', 'Offer price must be greater than LKR 0.', 'destructive')
      return
    }
    setOfferBusy(true)
    try {
      await createListingOffer(cow.id, cow.sellerId, cow.price, parsed)
      setOfferOpen(false)
      notify('Offer sent', 'Track your offer status inside Transactions.', 'success')
      navigate('/dashboard/transactions')
    } catch (issue) {
      notify(
        'Could not send offer',
        issue instanceof Error ? issue.message : 'Try again in a moment.',
        'destructive',
      )
    } finally {
      setOfferBusy(false)
    }
  }

  const handleReport = async (reason: string) => {
    setReportBusy(true)
    try {
      await reportListing(cow.id, 'misleading_listing', reason)
      setReportOpen(false)
      notify('Report submitted', 'Our moderation team will review this listing.', 'success')
    } catch (issue) {
      notify(
        'Could not submit report',
        issue instanceof Error ? issue.message : 'Try again in a moment.',
        'destructive',
      )
    } finally {
      setReportBusy(false)
    }
  }

  return (
    <>
      <Navbar />
      <main className="detail-page">
        <div className="container">
          <button
            type="button"
            className="back-link"
            onClick={() => (window.history.length > 1 ? navigate(-1) : navigate('/marketplace'))}
          >
            <ChevronLeft size={17} /> Back to marketplace
          </button>

          {!isApproved && (
            <div className="detail-status-banner">
              <ShieldCheck size={17} />
              <span>
                <b>Status: {cow.listingStatus}</b>
                {cow.rejectionReason ? ` — ${cow.rejectionReason}` : ' — Visible only to you and administrators.'}
              </span>
            </div>
          )}

          <div className="detail-grid">
            <div className="detail-gallery">
              <div className="detail-main-frame">
                {currentImage ? (
                  <AnimatePresence mode="wait">
                    <motion.img
                      key={currentImage}
                      initial={{ opacity: 0.72, scale: 1.015 }}
                      animate={{ opacity: 1, scale: 1 }}
                      exit={{ opacity: 0.72 }}
                      transition={{ duration: 0.22, ease: [0.22, 0.68, 0.32, 1] }}
                      className="detail-image"
                      src={currentImage}
                      alt={cow.title}
                    />
                  </AnimatePresence>
                ) : (
                  <div className="detail-image detail-image-empty">
                    <Leaf size={36} />
                    <span>No photographs attached yet</span>
                  </div>
                )}
                {galleryImages.length > 1 && (
                  <span className="detail-photo-count">
                    {activePhotoIndex + 1} / {galleryImages.length}
                  </span>
                )}
              </div>
              {galleryImages.length > 1 && (
                <div className="detail-thumb-row" role="list" aria-label="Listing photographs">
                  {galleryImages.map((src, index) => (
                    <button
                      type="button"
                      key={`${src}-${index}`}
                      className={`detail-thumb-btn ${index === activePhotoIndex ? 'active' : ''}`}
                      onClick={() => setActivePhotoIndex(index)}
                      aria-label={`View photo ${index + 1}`}
                    >
                      <img src={src} alt="" />
                    </button>
                  ))}
                </div>
              )}
            </div>

            <div className="detail-copy">
              <div className="detail-top-meta">
                <div className="card-location">
                  {cow.district} · {cow.city}
                </div>
                <button
                  type="button"
                  className={`detail-save-chip ${saved ? 'saved' : ''}`}
                  onClick={() => {
                    void toggleSaved(cow)
                  }}
                >
                  <Heart size={15} fill={saved ? 'currentColor' : 'none'} />
                  {saved ? 'Saved' : 'Save'}
                </button>
              </div>
              <div className="detail-title-row">
                <h1>{cow.title}</h1>
                {cow.sellerVerified && (
                  <span className="verified-badge static">
                    <BadgeCheck size={14} /> Verified
                  </span>
                )}
              </div>
              <p className="detail-description">{cow.description}</p>
              <div className="detail-price">
                {formatLkr(cow.price)}
                <small>asking price</small>
              </div>
              <div className="detail-spec-grid">
                <div>
                  <small>Breed</small>
                  <b>{cow.breed}</b>
                </div>
                <div>
                  <small>Gender</small>
                  <b>{cow.gender}</b>
                </div>
                <div>
                  <small>Age</small>
                  <b>{formatAge(cow.age, cow.ageMonths)}</b>
                </div>
                <div>
                  <small>Daily yield</small>
                  <b>{cow.dailyYield} litres</b>
                </div>
                <div>
                  <small>Health</small>
                  <b>{cow.health}</b>
                </div>
                <div>
                  <small>Vaccination</small>
                  <b>{cow.vaccination}</b>
                </div>
                {cow.pregnancy && (
                  <div>
                    <small>Pregnancy</small>
                    <b>{cow.pregnancy}</b>
                  </div>
                )}
                {cow.veterinaryStatus && (
                  <div>
                    <small>Vet check</small>
                    <b>{cow.veterinaryStatus}</b>
                  </div>
                )}
                {((cow.morningYield || 0) > 0 || (cow.eveningYield || 0) > 0) && (
                  <div>
                    <small>Morning / Evening</small>
                    <b>
                      {cow.morningYield || 0}L / {cow.eveningYield || 0}L
                    </b>
                  </div>
                )}
              </div>

              <div className="seller-box">
                <div className="seller-avatar">{initials(cow.seller)}</div>
                <div>
                  <small>Listed by</small>
                  <b>{cow.seller}</b>
                  {cow.sellerVerified && (
                    <span>
                      <BadgeCheck size={13} /> Verified seller
                    </span>
                  )}
                </div>
              </div>

              {contact?.phone && (
                <p className="seller-contact">
                  <ShieldCheck size={14} /> Seller phone <b>{contact.phone}</b> · visible to the
                  seller and Pasu admins only
                </p>
              )}

              <div className="detail-actions">
                {isOwner ? (
                  <>
                    <Link className="button button-dark" to="/dashboard/listings">
                      Manage in My listings
                    </Link>
                    {['draft', 'pending', 'rejected'].includes(cow.listingStatus || '') && (
                      <Link
                        className="button button-light"
                        to={`/dashboard/edit-listing/${cow.id}`}
                      >
                        Edit listing
                      </Link>
                    )}
                  </>
                ) : (
                  <>
                    <button
                      type="button"
                      className="button button-dark"
                      disabled={!isApproved}
                      onClick={() => {
                        const target = `/dashboard/messages?listing=${encodeURIComponent(cow.id)}`
                        if (account) navigate(target)
                        else navigate('/login', { state: { from: target } })
                      }}
                    >
                      <MessageCircle size={18} /> Message seller privately
                    </button>
                    {canMakeOffer && (
                      <button
                        type="button"
                        className="button button-light"
                        onClick={() => {
                          if (!account) {
                            navigate('/login', { state: { from: `/cattle/${cow.id}` } })
                            return
                          }
                          setOfferOpen(true)
                        }}
                      >
                        <HandCoins size={17} /> Make an offer
                      </button>
                    )}
                  </>
                )}
              </div>

              <div className="detail-footnote">
                <p className="private-note">
                  <ShieldCheck size={14} /> Your conversation stays inside Pasu. Phone numbers are
                  not shared.
                </p>
                {supabase && isUUID(cow.id) && account && !isOwner && (
                  <button
                    type="button"
                    className="report-inline-link"
                    onClick={() => setReportOpen(true)}
                  >
                    <Flag size={13} /> Report listing
                  </button>
                )}
              </div>
            </div>
          </div>
        </div>
      </main>

      <Dialog open={offerOpen} onOpenChange={setOfferOpen}>
        <DialogContent>
          <DialogHeader>
            <DialogTitle>Make an offer for {cow.title}</DialogTitle>
            <DialogDescription>
              Asking price is {formatLkr(cow.price)}. Your offer creates a tracked transaction with
              the seller.
            </DialogDescription>
          </DialogHeader>
          <form onSubmit={submitOffer} className="offer-dialog-form">
            <label className="offer-field">
              <span>Offer amount (LKR)</span>
              <input
                type="number"
                min="1"
                required
                value={offerAmount}
                onChange={event => setOfferAmount(event.target.value)}
              />
            </label>
            <DialogFooter>
              <Button
                type="button"
                variant="outline"
                onClick={() => setOfferOpen(false)}
                disabled={offerBusy}
              >
                Cancel
              </Button>
              <Button type="submit" disabled={offerBusy}>
                {offerBusy ? 'Sending…' : 'Send offer'}
              </Button>
            </DialogFooter>
          </form>
        </DialogContent>
      </Dialog>

      <ReasonDialog
        open={reportOpen}
        title="Report this listing?"
        description="Tell our team what looks inaccurate or suspicious so we can investigate."
        confirmLabel="Submit report"
        placeholder="Describe the issue with this listing..."
        busy={reportBusy}
        onCancel={() => setReportOpen(false)}
        onConfirm={handleReport}
      />

      <Footer />
    </>
  )
}

function SimplePage({ title, children }: { title: ReactNode; children?: ReactNode }) {
  return (
    <>
      <Navbar />
      <main className="simple-page">
        <div className="container">
          <p className="eyebrow">Pasu</p>
          <h1>{title}</h1>
          {children || (
            <p className="body-copy">
              This page is ready for the next part of your marketplace journey.
            </p>
          )}
        </div>
      </main>
      <Footer />
    </>
  )
}

function HowItWorks() {
  return (
    <SimplePage
      title={
        <>
          A better way to
          <br />
          <em>buy and sell.</em>
        </>
      }
    >
      <div className="public-story-grid">
        <div>
          <p className="body-copy">
            Pasu keeps the important parts close: real cattle details, private conversations, and a
            clear next step.
          </p>
          <Link className="button button-dark" to="/marketplace">
            Start browsing <ArrowUpRight size={16} />
          </Link>
        </div>
        <div className="story-list">
          {[
            ['Discover', 'Search by district, breed, yield and price.'],
            ['Compare', 'Look at health, vaccination and seller details together.'],
            ['Connect', 'Message the farmer securely inside Pasu.'],
            ['Decide', 'Arrange an inspection before you commit.'],
          ].map(([title, copy], index) => (
            <div key={title}>
              <span>0{index + 1}</span>
              <div>
                <h3>{title}</h3>
                <p>{copy}</p>
              </div>
            </div>
          ))}
        </div>
      </div>
    </SimplePage>
  )
}

function About() {
  return (
    <SimplePage
      title={
        <>
          The marketplace
          <br />
          <em>with a human side.</em>
        </>
      }
    >
      <div className="about-story">
        <p className="body-copy">
          Pasu is built for the people who know cattle best: the farmers raising them, the families
          looking to buy them, and the field representatives who keep the details honest.
        </p>
        <div className="about-values">
          <div>
            <ShieldCheck size={21} />
            <b>Clear by default</b>
            <span>Useful information before the first call.</span>
          </div>
          <div>
            <MessageCircle size={21} />
            <b>Direct by design</b>
            <span>Conversations belong to buyers and farmers.</span>
          </div>
          <div>
            <Leaf size={21} />
            <b>Made for the island</b>
            <span>Districts, LKR and farm realities included.</span>
          </div>
        </div>
      </div>
    </SimplePage>
  )
}

function Contact() {
  const [sent, setSent] = useState(false)
  const [supportEmail, setSupportEmail] = useState('hello@pasu.lk')
  const [name, setName] = useState('')
  const [phone, setPhone] = useState('')
  const [message, setMessage] = useState('')

  useEffect(() => {
    fetchPlatformSetting<string>('support_email')
      .then(email => {
        if (typeof email === 'string' && email.includes('@')) setSupportEmail(email)
      })
      .catch(() => undefined)
  }, [])

  const submit = (event: FormEvent) => {
    event.preventDefault()
    const subject = encodeURIComponent(`Pasu support enquiry from ${name.trim()}`)
    const body = encodeURIComponent(
      `Name: ${name.trim()}\nPhone: ${phone.trim()}\n\n${message.trim()}`,
    )
    window.location.href = `mailto:${supportEmail}?subject=${subject}&body=${body}`
    setSent(true)
  }

  return (
    <SimplePage
      title={
        <>
          Let’s talk about
          <br />
          <em>your next step.</em>
        </>
      }
    >
      <div className="contact-layout">
        <div>
          <p className="body-copy">
            Need help finding cattle, listing one, or getting your account ready? Send us a note and
            our team will get back to you on weekdays.
          </p>
          <a className="contact-email" href={`mailto:${supportEmail}`}>
            {supportEmail} <ArrowUpRight size={15} />
          </a>
          <button
            type="button"
            className="button button-light"
            style={{ marginTop: 14 }}
            onClick={() => {
              navigator.clipboard?.writeText(supportEmail).then(
                () => notify('Email copied', `${supportEmail} copied to clipboard.`, 'success'),
                () => notify('Copy email', `Write to ${supportEmail}.`, 'info'),
              )
            }}
          >
            <Copy size={14} /> Copy support email
          </button>
        </div>
        {sent ? (
          <div className="contact-success">
            <CheckMark />
            <h3>Your email app is ready.</h3>
            <p>
              If it did not open automatically, write directly to{' '}
              <a className="text-link" href={`mailto:${supportEmail}`}>
                {supportEmail}
              </a>
              .
            </p>
          </div>
        ) : (
          <form className="contact-form" onSubmit={submit}>
            <label>
              Your name
              <input
                required
                value={name}
                onChange={event => setName(event.target.value)}
                placeholder="How should we address you?"
              />
            </label>
            <label>
              Phone number
              <input
                required
                value={phone}
                onChange={event => setPhone(event.target.value)}
                placeholder="+94 77 123 4567"
              />
            </label>
            <label>
              How can we help?
              <textarea
                required
                value={message}
                onChange={event => setMessage(event.target.value)}
                placeholder="Tell us what you need..."
              />
            </label>
            <button className="button button-dark" type="submit">
              Open email draft <ArrowUpRight size={16} />
            </button>
          </form>
        )}
      </div>
    </SimplePage>
  )
}

function Privacy() {
  return (
    <SimplePage
      title={
        <>
          Your privacy,
          <br />
          <em>kept simple.</em>
        </>
      }
    >
      <div className="legal-copy">
        <p className="body-copy">
          Pasu collects only what is needed to run verified cattle listings and private buyer–seller
          conversations across Sri Lanka.
        </p>
        <div className="about-values">
          <div>
            <ShieldCheck size={21} />
            <b>Private phone numbers</b>
            <span>
              Your phone number is never exposed on public listings. Buyers and sellers talk inside
              Pasu until they choose otherwise.
            </span>
          </div>
          <div>
            <MessageCircle size={21} />
            <b>Participant-only messages</b>
            <span>
              Messages and attachments are protected by database row-level security and private
              storage policies.
            </span>
          </div>
          <div>
            <Leaf size={21} />
            <b>Clear account control</b>
            <span>
              You can update your farm details, district, and automated reply settings at any time
              from your workspace.
            </span>
          </div>
        </div>
      </div>
    </SimplePage>
  )
}

function Terms() {
  return (
    <SimplePage
      title={
        <>
          Clear terms for
          <br />
          <em>clear decisions.</em>
        </>
      }
    >
      <div className="story-list">
        <div>
          <span>01</span>
          <div>
            <h3>Honest listing details</h3>
            <p>
              Sellers must provide accurate breed, age, milk yield, health, and vaccination
              details. Administrators review new listings before publication.
            </p>
          </div>
        </div>
        <div>
          <span>02</span>
          <div>
            <h3>Direct inspection before payment</h3>
            <p>
              Pasu connects buyers and farmers directly. Always inspect the animal, health records,
              and transport arrangements before completing a sale.
            </p>
          </div>
        </div>
        <div>
          <span>03</span>
          <div>
            <h3>Respectful marketplace conduct</h3>
            <p>
              Abusive messages, misleading listings, or duplicate spam may be reported and can lead
              to account suspension.
            </p>
          </div>
        </div>
      </div>
    </SimplePage>
  )
}

function CheckMark() {
  return (
    <span className="contact-check">
      <ShieldCheck size={23} />
    </span>
  )
}

function Auth({ register = false }: { register?: boolean }) {
  const navigate = useNavigate()
  const location = useLocation()
  const { account, loading: accountLoading } = useAccountState()
  const loginState = location.state as {
    registered?: boolean
    email?: string
    notice?: string
    from?: string
  } | null
  const [identifierType, setIdentifierType] = useState<'email' | 'phone'>('email')
  const [identifier, setIdentifier] = useState(loginState?.email || '')
  const [fullName, setFullName] = useState('')
  const [email, setEmail] = useState('')
  const [phone, setPhone] = useState('')
  const [district, setDistrict] = useState('')
  const [city, setCity] = useState('')
  const [confirmPassword, setConfirmPassword] = useState('')
  const [password, setPassword] = useState('')
  const [showPassword, setShowPassword] = useState(false)
  const [error, setError] = useState('')
  const [notice, setNotice] = useState(
    loginState?.registered
      ? loginState.notice || 'Your account is ready. Log in with the details you used to register.'
      : '',
  )
  const [submitting, setSubmitting] = useState(false)

  const normalizePhone = (value: string) => {
    const digits = value.replace(/\D/g, '')
    return digits.startsWith('94') ? `+${digits}` : `+94${digits.replace(/^0/, '')}`
  }

  useEffect(() => {
    if (!register && loginState?.registered) {
      window.history.replaceState({}, document.title, window.location.pathname)
    }
  }, [loginState?.registered, register])

  if (!accountLoading && account) {
    const destination =
      loginState?.from || (account.role === 'admin' ? '/admin' : '/dashboard')
    return <Navigate to={destination} replace />
  }

  const submitCredentials = async (event: FormEvent) => {
    event.preventDefault()
    if (submitting) return
    setError('')
    setNotice('')

    if (register) {
      if (!fullName.trim() || !email.trim() || !phone.trim() || !district.trim() || !city.trim()) {
        setError('Complete every required account field.')
        return
      }
      if (password.length < 6) {
        setError('Use at least 6 characters for your password.')
        return
      }
      if (password !== confirmPassword) {
        setError('Passwords do not match.')
        return
      }
    } else {
      if (!identifier.trim() || password.length < 6) {
        setError(
          identifierType === 'email'
            ? 'Enter your email and a password with at least 6 characters.'
            : 'Enter your phone number and a password with at least 6 characters.',
        )
        return
      }
    }

    setSubmitting(true)
    try {
      const credentials =
        identifierType === 'email'
          ? { email: identifier.trim(), password }
          : { phone: normalizePhone(identifier), password }

      if (supabase) {
        if (register) {
          const result = await supabase.auth.signUp({
            email: email.trim(),
            password,
            options: {
              emailRedirectTo: `${window.location.origin}/login`,
              data: {
                full_name: fullName.trim(),
                phone_number: normalizePhone(phone),
                district: district.trim(),
                city: city.trim(),
                role: 'user',
              },
            },
          })
          if (result.error) throw result.error
          if (result.data.session) {
            await supabase.auth.signOut()
          }
          navigate('/login', {
            replace: true,
            state: {
              registered: true,
              email: email.trim(),
              from: loginState?.from,
              notice: result.data.session
                ? 'Account created. Log in with your new email and password to continue.'
                : 'Account created. Check your inbox to confirm your email, then log in.',
            },
          })
          return
        }

        const result = await supabase.auth.signInWithPassword(credentials)
        if (result.error) {
          if (
            identifierType === 'phone' &&
            /phone|provider|disabled|invalid login/i.test(result.error.message)
          ) {
            throw new Error(
              'Phone sign-in requires a verified phone account. Sign in with the email address you registered with.',
            )
          }
          throw result.error
        }
        if (!result.data.session || !result.data.user) {
          throw new Error('Your session could not be established. Please try again.')
        }
        const synced = await syncSupabaseAccount(result.data.user.id)
        const target =
          loginState?.from || (synced?.role === 'admin' ? '/admin' : '/dashboard')
        navigate(target, { replace: true })
        return
      } else {
        if (register) {
          saveAccount({
            name: fullName.trim(),
            email: email.trim(),
            phone: normalizePhone(phone),
            district: district.trim(),
            city: city.trim(),
            role: 'user',
          })
          navigate('/login', {
            replace: true,
            state: {
              registered: true,
              email: email.trim(),
              notice: 'Account created. Log in with your new password to continue.',
            },
          })
          return
        }
        saveAccount({
          name: 'Pasu User',
          email: identifierType === 'email' ? identifier : '',
          phone: identifierType === 'phone' ? identifier : '',
          district: district || 'Kandy',
          city: city || 'Gampola',
          role: 'user',
        })
        navigate(loginState?.from || '/dashboard', { replace: true })
      }
    } catch (reason) {
      setError(
        reason instanceof Error
          ? reason.message
          : 'We could not complete that request. Please try again.',
      )
    } finally {
      setSubmitting(false)
    }
  }

  const toast = submitting
    ? {
        tone: 'loading',
        message: register ? 'Creating your Pasu account...' : 'Checking your details securely...',
      }
    : error
      ? { tone: 'error', message: error }
      : notice
        ? { tone: 'success', message: notice }
        : null

  return (
    <>
      <Navbar />
      <main className="auth-page">
        {toast && (
          <div className={`auth-toast ${toast.tone}`} role={toast.tone === 'error' ? 'alert' : 'status'}>
            <span className="auth-toast-mark">
              {toast.tone === 'loading' ? '…' : toast.tone === 'error' ? '!' : '✓'}
            </span>
            <span>{toast.message}</span>
          </div>
        )}
        <div className="auth-card">
          <span className="auth-icon">
            <CircleUserRound size={25} />
          </span>
          <p className="eyebrow">{register ? 'Join Pasu' : 'Welcome back'}</p>
          <h1>{register ? 'One account. Every possibility.' : 'Good to see you.'}</h1>
          <p className="auth-copy">
            {register
              ? 'Create one account to buy cattle, list cattle, and manage your farm.'
              : 'Log in to buy cattle, list cattle, and manage everything from one workspace.'}
          </p>
          {notice && (
            <p className="auth-notice" role="status">
              {notice}
            </p>
          )}
          {!register && (
            <div className="auth-methods">
              <button
                type="button"
                className={identifierType === 'email' ? 'active' : ''}
                onClick={() => {
                  setIdentifierType('email')
                  setError('')
                  setNotice('')
                }}
              >
                Email
              </button>
              <button
                type="button"
                className={identifierType === 'phone' ? 'active' : ''}
                onClick={() => {
                  setIdentifierType('phone')
                  setError('')
                  setNotice('')
                }}
              >
                Phone number
              </button>
            </div>
          )}
          <form onSubmit={submitCredentials}>
            {register && (
              <>
                <label>
                  Full name
                  <input
                    required
                    value={fullName}
                    onChange={e => setFullName(e.target.value)}
                    placeholder="Your full name"
                  />
                </label>
                <label>
                  Email address
                  <input
                    required
                    type="email"
                    value={email}
                    onChange={e => setEmail(e.target.value)}
                    placeholder="you@example.com"
                  />
                </label>
                <label>
                  Phone number
                  <input
                    required
                    type="tel"
                    value={phone}
                    onChange={e => setPhone(e.target.value)}
                    placeholder="+94 77 123 4567"
                  />
                </label>
                <div className="auth-two-col">
                  <SearchableDropdown
                    label="District"
                    value={district}
                    options={districts}
                    onChange={setDistrict}
                    required
                    placeholder="Select district"
                  />
                  <label>
                    City / town
                    <input
                      required
                      value={city}
                      onChange={e => setCity(e.target.value)}
                      placeholder="Gampola"
                    />
                  </label>
                </div>
              </>
            )}
            {!register && (
              <label>
                {identifierType === 'email' ? 'Email address' : 'Phone number'}
                <input
                  required
                  type={identifierType === 'email' ? 'email' : 'tel'}
                  value={identifier}
                  onChange={e => setIdentifier(e.target.value)}
                  placeholder={
                    identifierType === 'email' ? 'you@example.com' : '+94 77 123 4567'
                  }
                />
              </label>
            )}
            <label>
              Password
              <div className="password-field">
                <input
                  required
                  type={showPassword ? 'text' : 'password'}
                  minLength={6}
                  value={password}
                  onChange={e => setPassword(e.target.value)}
                  placeholder="At least 6 characters"
                />
                <button
                  type="button"
                  className="password-toggle"
                  onClick={() => setShowPassword(previous => !previous)}
                  aria-label={showPassword ? 'Hide password' : 'Show password'}
                >
                  {showPassword ? <EyeOff size={16} /> : <Eye size={16} />}
                </button>
              </div>
            </label>
            {register && (
              <label>
                Confirm password
                <input
                  required
                  type={showPassword ? 'text' : 'password'}
                  minLength={6}
                  value={confirmPassword}
                  onChange={e => setConfirmPassword(e.target.value)}
                  placeholder="Repeat your password"
                />
              </label>
            )}
            <button className="button button-dark auth-submit" type="submit" disabled={submitting}>
              {submitting
                ? register
                  ? 'Creating account...'
                  : 'Signing you in...'
                : register
                  ? 'Create account'
                  : 'Log in'}{' '}
              {!submitting && <ArrowUpRight size={16} />}
            </button>
            {error && (
              <p className="form-error" role="alert">
                {error}
              </p>
            )}
            {!register && (
              <Link className="auth-forgot" to="/forgot-password">
                Forgot your password?
              </Link>
            )}
          </form>
          <p className="auth-foot">
            {register ? 'Already have an account? ' : 'New to Pasu? '}
            <Link to={register ? '/login' : '/register'} state={{ from: loginState?.from }}>
              {register ? 'Log in' : 'Create an account'}
            </Link>
          </p>
        </div>
      </main>
      <Footer />
    </>
  )
}

function initials(name: string) {
  const parts = name.trim().split(' ').filter(Boolean)
  return parts.slice(0, 2).map(part => part.charAt(0).toUpperCase()).join('') || 'PS'
}

function Credits() {
  return (
    <SimplePage
      title={
        <>
          Photo credits,
          <br />
          <em>given properly.</em>
        </>
      }
    >
      <p className="body-copy credits-intro">
        The preview listings use freely licensed photographs from Wikimedia Commons, lightened for
        faster loading. They illustrate the sample listings and are not photos of the animals
        described. Each photograph remains the work of its photographer and is used under the
        licence shown.
      </p>
      <div className="credits-list">
        {photoCredits.map(item => (
          <article className="credit-row" key={item.file}>
            <img src={item.file} alt="" loading="lazy" decoding="async" />
            <div>
              <b>{item.photographer}</b>
              <span>{item.licence}</span>
              <a href={item.source} target="_blank" rel="noreferrer">
                View original <ArrowUpRight size={13} />
              </a>
            </div>
          </article>
        ))}
      </div>
      <p className="body-copy">
        Cattle listed by real sellers are photographed by the seller, and those images stay with the
        listing. Questions about an image? Write to{' '}
        <a className="text-link" href="mailto:hello@pasu.lk">
          hello@pasu.lk
        </a>
        .
      </p>
    </SimplePage>
  )
}

function ForgotPassword() {
  const [email, setEmail] = useState('')
  const [status, setStatus] = useState('')
  const [error, setError] = useState('')
  const [busy, setBusy] = useState(false)
  const submit = async (event: FormEvent) => {
    event.preventDefault()
    if (busy) return
    setBusy(true)
    setError('')
    setStatus('')
    try {
      await sendPasswordReset(email)
      setStatus(
        'If that address has a Pasu account, a reset link is on its way. Check your inbox and spam folder.',
      )
    } catch (reason) {
      setError(reason instanceof Error ? reason.message : 'The reset email could not be sent.')
    } finally {
      setBusy(false)
    }
  }
  return (
    <>
      <Navbar />
      <main className="auth-page">
        <div className="auth-card">
          <span className="auth-icon">
            <CircleUserRound size={25} />
          </span>
          <p className="eyebrow">Password recovery</p>
          <h1>Reset your password.</h1>
          <p className="auth-copy">
            Enter the email address on your Pasu account and we will send a link to choose a new
            password.
          </p>
          {status && (
            <p className="auth-notice" role="status">
              {status}
            </p>
          )}
          <form onSubmit={submit}>
            <label>
              Email address
              <input
                required
                type="email"
                value={email}
                onChange={event => setEmail(event.target.value)}
                placeholder="you@example.com"
              />
            </label>
            <button className="button button-dark auth-submit" type="submit" disabled={busy}>
              {busy ? 'Sending reset link...' : 'Send reset link'}
            </button>
            {error && (
              <p className="form-error" role="alert">
                {error}
              </p>
            )}
          </form>
          <p className="auth-foot">
            <Link to="/login">Back to log in</Link>
          </p>
        </div>
      </main>
      <Footer />
    </>
  )
}

function ResetPassword() {
  const navigate = useNavigate()
  const [password, setPassword] = useState('')
  const [confirm, setConfirm] = useState('')
  const [error, setError] = useState('')
  const [busy, setBusy] = useState(false)
  const submit = async (event: FormEvent) => {
    event.preventDefault()
    if (busy) return
    setError('')
    if (password !== confirm) {
      setError('Passwords do not match.')
      return
    }
    setBusy(true)
    try {
      await updatePassword(password)
      notify('Password updated', 'You are signed in with your new password.', 'success')
      navigate('/dashboard', { replace: true })
    } catch (reason) {
      setError(
        reason instanceof Error
          ? reason.message
          : 'Your password could not be updated. Open the newest link in your email and try again.',
      )
    } finally {
      setBusy(false)
    }
  }
  return (
    <>
      <Navbar />
      <main className="auth-page">
        <div className="auth-card">
          <span className="auth-icon">
            <CircleUserRound size={25} />
          </span>
          <p className="eyebrow">New password</p>
          <h1>Choose a new password.</h1>
          <p className="auth-copy">
            Pick something you have not used on Pasu before. You will be signed in once it is saved.
          </p>
          <form onSubmit={submit}>
            <label>
              New password
              <input
                required
                type="password"
                minLength={8}
                value={password}
                onChange={event => setPassword(event.target.value)}
                placeholder="At least 8 characters"
              />
            </label>
            <label>
              Confirm new password
              <input
                required
                type="password"
                minLength={8}
                value={confirm}
                onChange={event => setConfirm(event.target.value)}
                placeholder="Repeat your new password"
              />
            </label>
            <button className="button button-dark auth-submit" type="submit" disabled={busy}>
              {busy ? 'Saving password...' : 'Save new password'}
            </button>
            {error && (
              <p className="form-error" role="alert">
                {error}
              </p>
            )}
          </form>
          <p className="auth-foot">
            <Link to="/login">Back to log in</Link>
          </p>
        </div>
      </main>
      <Footer />
    </>
  )
}

const ROUTE_TITLES: Array<[RegExp, string]> = [
  [/^\/$/, 'PasuLK'],
  [/^\/(marketplace|browse)/, 'Browse Dairy Cattle — PasuLK'],
  [/^\/cattle\//, 'Cattle Listing — PasuLK'],
  [/^\/login/, 'Log In — PasuLK'],
  [/^\/register/, 'Create Account — PasuLK'],
  [/^\/forgot-password/, 'Reset Password — PasuLK'],
  [/^\/reset-password/, 'Choose New Password — PasuLK'],
  [/^\/admin/, 'Admin Console — PasuLK'],
  [/^\/dashboard/, 'Workspace — PasuLK'],
  [/^\/how-it-works/, 'How PasuLK Works — PasuLK'],
  [/^\/about/, 'About — PasuLK'],
  [/^\/contact/, 'Contact Support — PasuLK'],
  [/^\/credits/, 'Photo Credits — PasuLK'],
  [/^\/privacy/, 'Privacy — PasuLK'],
  [/^\/terms/, 'Terms — PasuLK'],
]

function RouteTitleSync() {
  const { pathname } = useLocation()
  useEffect(() => {
    const matched = ROUTE_TITLES.find(([pattern]) => pattern.test(pathname))
    document.title = matched ? matched[1] : 'PasuLK'
    window.scrollTo({ top: 0, behavior: 'auto' })
  }, [pathname])
  return null
}

function DashboardRouteFallback() {
  return (
    <div
      style={{
        minHeight: '70vh',
        display: 'grid',
        placeItems: 'center',
        padding: '48px 24px',
        color: '#214535',
        fontSize: '14px',
        fontWeight: 500,
      }}
    >
      Loading workspace...
    </div>
  )
}

class AppErrorBoundary extends Component<
  { children: ReactNode },
  { hasError: boolean }
> {
  state = { hasError: false }

  static getDerivedStateFromError(): { hasError: boolean } {
    return { hasError: true }
  }

  componentDidCatch(error: Error, info: ErrorInfo) {
    console.error('Unhandled view error:', error, info)
  }

  render() {
    if (this.state.hasError) {
      return (
        <SimplePage title="Something went wrong.">
          <p className="body-copy">
            We hit an unexpected issue loading this view. Reload the page or return to the
            marketplace to continue.
          </p>
          <div className="empty-state-actions" style={{ marginTop: 22 }}>
            <button
              type="button"
              className="button button-dark"
              onClick={() => window.location.reload()}
            >
              Reload page
            </button>
            <a className="button button-light" href="/marketplace">
              Browse cattle
            </a>
          </div>
        </SimplePage>
      )
    }
    return this.props.children
  }
}

function NotFound() {
  return (
    <SimplePage
      title={
        <>
          Page not
          <br />
          <em>found.</em>
        </>
      }
    >
      <p className="body-copy">
        The link you followed may have moved or no longer exists. Head back to the marketplace to
        browse verified cattle across Sri Lanka.
      </p>
      <div className="empty-state-actions" style={{ marginTop: 22 }}>
        <Link className="button button-dark" to="/marketplace">
          Browse cattle
        </Link>
        <Link className="button button-light" to="/">
          Back to home
        </Link>
      </div>
    </SimplePage>
  )
}

function App() {
  return (
    <MotionConfig reducedMotion="user">
      <BrowserRouter>
        <RouteTitleSync />
        <SavedListingsProvider>
          <AppErrorBoundary>
            <PageTransition>
              <Routes>
                <Route path="/" element={<Home />} />
                <Route path="/marketplace" element={<Marketplace />} />
                <Route path="/browse" element={<Marketplace />} />
                <Route path="/cattle/:id" element={<Detail />} />
                <Route path="/login" element={<Auth />} />
                <Route path="/register" element={<Auth register />} />
                <Route
                  path="/dashboard/*"
                  element={
                    <Suspense fallback={<DashboardRouteFallback />}>
                      <Dashboard />
                    </Suspense>
                  }
                />
                <Route
                  path="/admin/*"
                  element={
                    <Suspense fallback={<DashboardRouteFallback />}>
                      <Dashboard />
                    </Suspense>
                  }
                />
                <Route path="/forgot-password" element={<ForgotPassword />} />
                <Route path="/reset-password" element={<ResetPassword />} />
                <Route path="/how-it-works" element={<HowItWorks />} />
                <Route path="/about" element={<About />} />
                <Route path="/contact" element={<Contact />} />
                <Route path="/credits" element={<Credits />} />
                <Route path="/privacy" element={<Privacy />} />
                <Route path="/terms" element={<Terms />} />
                <Route path="*" element={<NotFound />} />
              </Routes>
            </PageTransition>
          </AppErrorBoundary>
          <Toaster position="top-right" />
        </SavedListingsProvider>
      </BrowserRouter>
    </MotionConfig>
  )
}

export default App
