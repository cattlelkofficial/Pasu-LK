import type { ReactNode } from 'react'
import { Link } from 'react-router-dom'
import { Bar, BarChart, CartesianGrid, XAxis, YAxis } from 'recharts'
import { ArrowUpRight, type LucideIcon } from 'lucide-react'
import { Badge } from '@/components/ui/badge'
import {
  Card,
  CardAction,
  CardContent,
  CardDescription,
  CardFooter,
  CardHeader,
  CardTitle,
} from '@/components/ui/card'
import {
  ChartContainer,
  ChartTooltip,
  ChartTooltipContent,
  type ChartConfig,
} from '@/components/ui/chart'
import {
  Empty,
  EmptyContent,
  EmptyDescription,
  EmptyHeader,
  EmptyMedia,
  EmptyTitle,
} from '@/components/ui/empty'
import { Skeleton } from '@/components/ui/skeleton'
import { cn } from '@/lib/utils'

const STATUS_STYLE_MAP: Record<string, { variant: 'default' | 'secondary' | 'destructive' | 'outline'; className?: string }> = {
  approved: { variant: 'secondary', className: 'bg-[#e5efd3] text-[#214535] border-[#cde0ab]' },
  completed: { variant: 'secondary', className: 'bg-[#e5efd3] text-[#214535] border-[#cde0ab]' },
  active: { variant: 'secondary', className: 'bg-[#e5efd3] text-[#214535] border-[#cde0ab]' },
  verified: { variant: 'secondary', className: 'bg-[#e5efd3] text-[#214535] border-[#cde0ab]' },
  resolved: { variant: 'secondary', className: 'bg-[#e5efd3] text-[#214535] border-[#cde0ab]' },
  replied: { variant: 'secondary', className: 'bg-[#e5efd3] text-[#214535] border-[#cde0ab]' },
  admin: { variant: 'default', className: 'bg-[#214535] text-white' },
  supabase: { variant: 'secondary', className: 'bg-[#e5efd3] text-[#214535]' },
  live: { variant: 'secondary', className: 'bg-[#e5efd3] text-[#214535]' },
  pending: { variant: 'secondary', className: 'bg-[#f4e4cb] text-[#8a5d22] border-[#ebd2aa]' },
  investigating: { variant: 'secondary', className: 'bg-[#f4e4cb] text-[#8a5d22] border-[#ebd2aa]' },
  open: { variant: 'secondary', className: 'bg-[#f4e4cb] text-[#8a5d22] border-[#ebd2aa]' },
  rejected: { variant: 'destructive', className: 'bg-[#f5e0d9] text-[#9e3f2a] border-[#ebc3b6]' },
  cancelled: { variant: 'destructive', className: 'bg-[#f5e0d9] text-[#9e3f2a] border-[#ebc3b6]' },
  suspended: { variant: 'destructive', className: 'bg-[#f5e0d9] text-[#9e3f2a] border-[#ebc3b6]' },
  blocked: { variant: 'destructive', className: 'bg-[#f5e0d9] text-[#9e3f2a] border-[#ebc3b6]' },
}

/**
 * Semantic status pill backed by shadcn/ui Badge and mapped to Pasu palette tones.
 */
export function StatusBadge({
  status,
  label,
  className,
}: {
  status: string
  label?: string
  className?: string
}) {
  const key = status.toLowerCase().trim()
  const style = STATUS_STYLE_MAP[key] || { variant: 'outline' as const }
  return (
    <Badge variant={style.variant} className={cn('capitalize', style.className, className)}>
      {label ?? status.replace(/_/g, ' ')}
    </Badge>
  )
}

/**
 * KPI metric card built on shadcn/ui Card with optional route link and lime accent bar.
 */
export function StatCard({
  label,
  value,
  detail,
  tone = '',
  path,
  onClick,
}: {
  label: string
  value: string
  detail: string
  tone?: string
  path?: string
  onClick?: () => void
}) {
  const card = (
    <Card
      size="sm"
      className={cn(
        'h-full gap-2 border-border/70 bg-card shadow-xs transition-all duration-200 hover:-translate-y-0.5 hover:shadow-md',
        tone === 'lime' && 'border-t-[3px] border-t-[#c8df71]',
      )}
    >
      <CardHeader className="pb-1">
        <CardDescription className="text-xs font-medium text-muted-foreground">
          {label}
        </CardDescription>
        {(path || onClick) && (
          <CardAction>
            <ArrowUpRight className="size-3.5 text-muted-foreground/70" />
          </CardAction>
        )}
      </CardHeader>
      <CardContent className="pt-0">
        <CardTitle className="text-2xl font-bold tracking-tight tabular-nums text-foreground">
          {value}
        </CardTitle>
      </CardContent>
      <CardFooter className="mt-auto border-0 bg-transparent pt-0 pb-2 text-[11px] text-[#5c7860]">
        {detail}
      </CardFooter>
    </Card>
  )

  if (onClick) {
    return (
      <button
        type="button"
        onClick={onClick}
        className="block h-full w-full text-left focus-visible:outline-none"
      >
        {card}
      </button>
    )
  }

  return path ? (
    <Link to={path} className="block h-full focus-visible:outline-none">
      {card}
    </Link>
  ) : (
    card
  )
}

/**
 * Interactive dashboard bar chart powered by shadcn/ui Chart + Recharts.
 */
export function ActivityChart({
  labels,
  values,
  title,
  sourceLabel,
}: {
  labels: string[]
  values: number[]
  title: string
  sourceLabel: string
}) {
  const chartData = labels.map((label, index) => ({
    label,
    count: values[index] ?? 0,
  }))

  const chartConfig = {
    count: {
      label: title,
      color: '#c8df71',
    },
  } satisfies ChartConfig

  return (
    <Card className="border-border/70 shadow-xs">
      <CardHeader>
        <CardDescription className="text-[10px] font-bold tracking-[0.12em] text-[#c86d4d] uppercase">
          Live activity
        </CardDescription>
        <CardTitle className="text-lg font-semibold tracking-tight">{title}</CardTitle>
        <CardAction>
          <StatusBadge status="approved" label={sourceLabel} />
        </CardAction>
      </CardHeader>
      <CardContent>
        <ChartContainer config={chartConfig} className="h-[260px] w-full aspect-auto">
          <BarChart
            accessibilityLayer
            data={chartData}
            margin={{ top: 12, right: 8, left: -16, bottom: 0 }}
          >
            <CartesianGrid vertical={false} stroke="#e8ebe1" />
            <XAxis
              dataKey="label"
              tickLine={false}
              axisLine={false}
              tickMargin={8}
              tick={{ fill: '#758078', fontSize: 11 }}
            />
            <YAxis
              allowDecimals={false}
              tickLine={false}
              axisLine={false}
              width={40}
              tick={{ fill: '#758078', fontSize: 11 }}
            />
            <ChartTooltip cursor={{ fill: 'rgba(200, 223, 113, 0.16)' }} content={<ChartTooltipContent hideLabel />} />
            <Bar
              dataKey="count"
              fill="var(--color-count)"
              stroke="#214535"
              strokeWidth={1}
              radius={[4, 4, 0, 0]}
              maxBarSize={44}
            />
          </BarChart>
        </ChartContainer>
      </CardContent>
    </Card>
  )
}

/**
 * Empty state layout built on shadcn/ui Empty primitives.
 */
export function DashboardEmpty({
  icon: Icon,
  title,
  description,
  action,
  className,
}: {
  icon: LucideIcon
  title: string
  description: string
  action?: ReactNode
  className?: string
}) {
  return (
    <Empty className={cn('border border-dashed border-border bg-card/80 py-14', className)}>
      <EmptyHeader>
        <EmptyMedia variant="icon" className="size-10 rounded-full bg-[#edeade] text-[#c86d4d]">
          <Icon className="size-5" />
        </EmptyMedia>
        <EmptyTitle className="text-lg font-medium text-foreground">{title}</EmptyTitle>
        <EmptyDescription>{description}</EmptyDescription>
      </EmptyHeader>
      {action && <EmptyContent>{action}</EmptyContent>}
    </Empty>
  )
}

/**
 * Grid of KPI + chart skeletons while dashboard summaries load.
 */
export function OverviewSkeleton() {
  return (
    <div className="space-y-5">
      <div className="grid grid-cols-2 gap-3.5 lg:grid-cols-4">
        {Array.from({ length: 8 }).map((_, idx) => (
          <Card key={idx} size="sm" className="gap-2">
            <CardHeader>
              <Skeleton className="h-3.5 w-24" />
            </CardHeader>
            <CardContent>
              <Skeleton className="h-7 w-16" />
            </CardContent>
            <CardFooter className="border-0 bg-transparent">
              <Skeleton className="h-3 w-28" />
            </CardFooter>
          </Card>
        ))}
      </div>
      <div className="grid gap-5 lg:grid-cols-[1.35fr_0.65fr]">
        <Card>
          <CardHeader>
            <Skeleton className="h-3 w-20" />
            <Skeleton className="h-5 w-44" />
          </CardHeader>
          <CardContent>
            <Skeleton className="h-[260px] w-full" />
          </CardContent>
        </Card>
        <Card>
          <CardHeader>
            <Skeleton className="h-5 w-40" />
            <Skeleton className="h-12 w-full" />
          </CardHeader>
        </Card>
      </div>
    </div>
  )
}

/**
 * Row skeleton placeholder for tables and vertical queues.
 */
export function RowsSkeleton({ count = 4 }: { count?: number }) {
  return (
    <div className="divide-y divide-border/60 p-4">
      {Array.from({ length: count }).map((_, idx) => (
        <div key={idx} className="flex items-center gap-4 py-3.5">
          <Skeleton className="size-9 shrink-0 rounded-full" />
          <div className="flex-1 space-y-2">
            <Skeleton className="h-3.5 w-2/5" />
            <Skeleton className="h-3 w-3/5" />
          </div>
          <Skeleton className="h-6 w-20 rounded-full" />
        </div>
      ))}
    </div>
  )
}
