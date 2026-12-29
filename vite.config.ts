import path from 'path'
import react from '@vitejs/plugin-react'
import { defineConfig, loadEnv } from 'vite'
import tailwindcss from '@tailwindcss/vite'

function firstNonEmpty(...values: Array<string | undefined>): string {
  for (const value of values) {
    const trimmed = value?.trim()
    if (trimmed) return trimmed
  }
  return ''
}

// https://vite.dev/config/
export default defineConfig(({ mode }) => {
  const fileEnv = loadEnv(mode, import.meta.dirname, '')
  const readEnv = (key: string) => firstNonEmpty(process.env[key], fileEnv[key])

  // Forward only public client Supabase values so builds on Vercel work whether
  // env vars use VITE_*, NEXT_PUBLIC_*, or default Supabase integration names,
  // without exposing private server secrets (service_role, JWT, DB credentials).
  const publicSupabaseUrl = firstNonEmpty(
    readEnv('VITE_SUPABASE_URL'),
    readEnv('NEXT_PUBLIC_SUPABASE_URL'),
    readEnv('SUPABASE_URL'),
  )
  const publicSupabaseAnonKey = firstNonEmpty(
    readEnv('VITE_SUPABASE_ANON_KEY'),
    readEnv('VITE_SUPABASE_PUBLISHABLE_KEY'),
    readEnv('NEXT_PUBLIC_SUPABASE_ANON_KEY'),
    readEnv('NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY'),
    readEnv('SUPABASE_ANON_KEY'),
    readEnv('SUPABASE_PUBLISHABLE_KEY'),
  )

  return {
    resolve: {
      alias: {
        '@': path.resolve(import.meta.dirname, './src'),
      },
    },
    define: {
      __PASU_SUPABASE_URL__: JSON.stringify(publicSupabaseUrl),
      __PASU_SUPABASE_ANON_KEY__: JSON.stringify(publicSupabaseAnonKey),
    },
    plugins: [react(), tailwindcss()],
    build: {
      rolldownOptions: {
        output: {
          manualChunks(id) {
            if (!id.includes('node_modules')) return
            if (id.includes('@supabase')) return 'vendor-supabase'
            if (id.includes('framer-motion')) return 'vendor-motion'
            if (id.includes('chart.js') || id.includes('recharts') || id.includes('d3-')) {
              return 'vendor-charts'
            }
            if (id.includes('radix-ui') || id.includes('lucide-react')) return 'vendor-ui'
          },
        },
      },
    },
  }
})
