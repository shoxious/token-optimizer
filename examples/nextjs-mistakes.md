# CRITICAL MISTAKES — my-nextjs-app
# Bugs that took >1 hour to debug.

N+1 on /api/posts → missing `.include({ author: true })` in Prisma → always eager-load relations in list queries
Auth cookie not set in prod → SameSite=Lax fails cross-origin → use SameSite=None;Secure for cross-domain auth
Hydration mismatch → Date.now() in render → use useEffect or pass timestamp from server
Image optimization error → next/image missing domain in next.config.js → add to remotePatterns
Build fails on Vercel → env vars not prefixed NEXT_PUBLIC_ → client vars must have prefix
