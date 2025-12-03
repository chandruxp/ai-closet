# AI Closet - Implementation Guide
**Step-by-Step Development Guide for Vercel + Supabase**

---

## Quick Start

### Prerequisites
```bash
node >= 18.x
npm >= 9.x
git
Vercel account
Supabase account
```

### Initial Setup

#### 1. Create Supabase Project
```bash
# Visit https://supabase.com/dashboard
# Create new project: ai-closet-prod
# Save these credentials:
NEXT_PUBLIC_SUPABASE_URL=https://xxxxx.supabase.co
NEXT_PUBLIC_SUPABASE_ANON_KEY=eyJxxx...
SUPABASE_SERVICE_ROLE_KEY=eyJxxx...
```

#### 2. Create Next.js Project
```bash
# Create Next.js app with TypeScript
npx create-next-app@latest ai-closet-web --typescript --tailwind --app --no-src

cd ai-closet-web

# Install dependencies
npm install @supabase/supabase-js @supabase/auth-helpers-nextjs
npm install @tanstack/react-query zustand
npm install date-fns uuid
npm install -D @types/uuid

# Install UI components
npx shadcn-ui@latest init
npx shadcn-ui@latest add button card input label select dialog
```

#### 3. Configure Environment Variables
```bash
# .env.local
NEXT_PUBLIC_SUPABASE_URL=https://xxxxx.supabase.co
NEXT_PUBLIC_SUPABASE_ANON_KEY=eyJxxx...
SUPABASE_SERVICE_ROLE_KEY=eyJxxx...

# AI Service Keys
OPENAI_API_KEY=sk-xxx
FAL_API_KEY=xxx
KWAI_ACCESS_KEY=xxx
KWAI_SECRET_KEY=xxx

# External APIs
WEATHER_API_KEY=xxx
GOOGLE_CALENDAR_CLIENT_ID=xxx
GOOGLE_CALENDAR_CLIENT_SECRET=xxx

# Payments
STRIPE_SECRET_KEY=sk_test_xxx
NEXT_PUBLIC_STRIPE_PUBLISHABLE_KEY=pk_test_xxx
```

#### 4. Initialize Supabase Database
```sql
-- Run in Supabase SQL Editor
-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Create tables (see CLOUD_ARCHITECTURE_PLAN.md section 3.1)
-- Copy and paste the full schema

-- Enable Row Level Security
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
-- ... (enable for all tables)

-- Create RLS policies (see section 3.3)

-- Create indexes (see section 3.2)
```

#### 5. Configure Supabase Storage
```sql
-- Create storage buckets
INSERT INTO storage.buckets (id, name, public)
VALUES
  ('clothing-images', 'clothing-images', false),
  ('outfit-images', 'outfit-images', false),
  ('user-photos', 'user-photos', false),
  ('tryon-results', 'tryon-results', false);

-- Set up storage policies
CREATE POLICY "Users can upload own clothing images"
ON storage.objects FOR INSERT
WITH CHECK (
  bucket_id = 'clothing-images' AND
  auth.uid()::text = (storage.foldername(name))[1]
);

CREATE POLICY "Users can view own clothing images"
ON storage.objects FOR SELECT
USING (
  bucket_id = 'clothing-images' AND
  auth.uid()::text = (storage.foldername(name))[1]
);

-- Repeat for other buckets
```

---

## Project Structure

```
ai-closet-web/
├── app/
│   ├── (auth)/
│   │   ├── login/
│   │   │   └── page.tsx
│   │   ├── signup/
│   │   │   └── page.tsx
│   │   └── onboarding/
│   │       └── page.tsx
│   │
│   ├── (dashboard)/
│   │   ├── layout.tsx
│   │   ├── wardrobe/
│   │   │   ├── page.tsx
│   │   │   └── [id]/page.tsx
│   │   ├── outfits/
│   │   │   ├── page.tsx
│   │   │   ├── new/page.tsx
│   │   │   └── [id]/page.tsx
│   │   ├── recommendations/
│   │   │   └── page.tsx
│   │   ├── calendar/
│   │   │   └── page.tsx
│   │   ├── analytics/
│   │   │   └── page.tsx
│   │   └── social/
│   │       └── page.tsx
│   │
│   ├── api/
│   │   ├── auth/
│   │   │   └── [...auth]/route.ts
│   │   ├── wardrobe/
│   │   │   ├── items/route.ts
│   │   │   └── upload/route.ts
│   │   ├── ai/
│   │   │   ├── categorize/route.ts
│   │   │   ├── remove-background/route.ts
│   │   │   └── tryon/route.ts
│   │   ├── outfits/
│   │   │   └── route.ts
│   │   ├── recommendations/
│   │   │   ├── daily/route.ts
│   │   │   └── feedback/route.ts
│   │   ├── analytics/
│   │   │   └── route.ts
│   │   └── social/
│   │       └── route.ts
│   │
│   ├── layout.tsx
│   └── page.tsx
│
├── components/
│   ├── auth/
│   │   ├── LoginForm.tsx
│   │   ├── SignupForm.tsx
│   │   └── OnboardingQuiz.tsx
│   ├── wardrobe/
│   │   ├── ClothingGrid.tsx
│   │   ├── ClothingCard.tsx
│   │   ├── ClothingDetail.tsx
│   │   ├── UploadModal.tsx
│   │   └── FilterBar.tsx
│   ├── outfits/
│   │   ├── OutfitGrid.tsx
│   │   ├── OutfitCard.tsx
│   │   ├── OutfitCanvas.tsx
│   │   └── OutfitBuilder.tsx
│   ├── recommendations/
│   │   ├── DailyOutfit.tsx
│   │   ├── WeatherCard.tsx
│   │   └── FeedbackButtons.tsx
│   ├── analytics/
│   │   ├── WearFrequencyChart.tsx
│   │   ├── SustainabilityScore.tsx
│   │   └── UnusedItemsList.tsx
│   ├── social/
│   │   ├── SocialFeed.tsx
│   │   ├── OutfitPost.tsx
│   │   └── FeedbackPanel.tsx
│   └── ui/
│       └── ... (shadcn components)
│
├── lib/
│   ├── supabase/
│   │   ├── client.ts
│   │   ├── server.ts
│   │   └── middleware.ts
│   ├── ai/
│   │   ├── openai.ts
│   │   ├── fal.ts
│   │   └── kwai.ts
│   ├── services/
│   │   ├── wardrobe.ts
│   │   ├── outfits.ts
│   │   ├── recommendations.ts
│   │   ├── analytics.ts
│   │   └── social.ts
│   └── utils/
│       ├── image.ts
│       ├── storage.ts
│       └── validation.ts
│
├── hooks/
│   ├── useAuth.ts
│   ├── useWardrobe.ts
│   ├── useOutfits.ts
│   ├── useRecommendations.ts
│   └── useAnalytics.ts
│
├── types/
│   ├── database.ts
│   ├── models.ts
│   └── api.ts
│
├── .env.local
├── next.config.js
├── tailwind.config.js
├── tsconfig.json
└── package.json
```

---

## Core Implementation Examples

### 1. Supabase Client Setup

```typescript
// lib/supabase/client.ts
import { createClientComponentClient } from '@supabase/auth-helpers-nextjs'
import type { Database } from '@/types/database'

export const createClient = () => {
  return createClientComponentClient<Database>()
}

// lib/supabase/server.ts
import { createServerComponentClient } from '@supabase/auth-helpers-nextjs'
import { cookies } from 'next/headers'
import type { Database } from '@/types/database'

export const createServerClient = () => {
  return createServerComponentClient<Database>({
    cookies,
  })
}
```

### 2. Authentication Flow

```typescript
// app/(auth)/login/page.tsx
'use client'

import { useState } from 'react'
import { createClient } from '@/lib/supabase/client'
import { useRouter } from 'next/navigation'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'

export default function LoginPage() {
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [loading, setLoading] = useState(false)
  const router = useRouter()
  const supabase = createClient()

  const handleLogin = async (e: React.FormEvent) => {
    e.preventDefault()
    setLoading(true)

    const { data, error } = await supabase.auth.signInWithPassword({
      email,
      password,
    })

    if (error) {
      console.error('Login error:', error)
      // Show error toast
    } else {
      router.push('/wardrobe')
    }

    setLoading(false)
  }

  const handleGoogleLogin = async () => {
    const { error } = await supabase.auth.signInWithOAuth({
      provider: 'google',
      options: {
        redirectTo: `${window.location.origin}/auth/callback`,
      },
    })

    if (error) {
      console.error('OAuth error:', error)
    }
  }

  return (
    <div className="min-h-screen flex items-center justify-center">
      <div className="max-w-md w-full space-y-8">
        <h2 className="text-3xl font-bold text-center">Sign in to AI Closet</h2>

        <form onSubmit={handleLogin} className="space-y-6">
          <Input
            type="email"
            placeholder="Email"
            value={email}
            onChange={(e) => setEmail(e.target.value)}
            required
          />
          <Input
            type="password"
            placeholder="Password"
            value={password}
            onChange={(e) => setPassword(e.target.value)}
            required
          />
          <Button type="submit" className="w-full" disabled={loading}>
            {loading ? 'Signing in...' : 'Sign in'}
          </Button>
        </form>

        <div className="relative">
          <div className="absolute inset-0 flex items-center">
            <div className="w-full border-t" />
          </div>
          <div className="relative flex justify-center text-sm">
            <span className="px-2 bg-white">Or continue with</span>
          </div>
        </div>

        <Button
          variant="outline"
          className="w-full"
          onClick={handleGoogleLogin}
        >
          Continue with Google
        </Button>
      </div>
    </div>
  )
}
```

### 3. Image Upload with Background Removal

```typescript
// app/api/wardrobe/upload/route.ts
import { NextRequest, NextResponse } from 'next/server'
import { createServerClient } from '@/lib/supabase/server'
import { removeBackground } from '@/lib/ai/fal'
import { categorizeClothing } from '@/lib/ai/openai'
import { v4 as uuidv4 } from 'uuid'

export async function POST(request: NextRequest) {
  try {
    const supabase = createServerClient()

    // Check authentication
    const { data: { user }, error: authError } = await supabase.auth.getUser()
    if (authError || !user) {
      return NextResponse.json({ error: 'Unauthorized' }, { status: 401 })
    }

    // Parse form data
    const formData = await request.formData()
    const image = formData.get('image') as File
    const metadata = JSON.parse(formData.get('metadata') as string || '{}')

    if (!image) {
      return NextResponse.json({ error: 'No image provided' }, { status: 400 })
    }

    // Generate unique ID
    const itemId = uuidv4()
    const fileName = `${user.id}/${itemId}`

    // Upload original image to Supabase Storage
    const arrayBuffer = await image.arrayBuffer()
    const { data: uploadData, error: uploadError } = await supabase.storage
      .from('clothing-images')
      .upload(`${fileName}/original.jpg`, arrayBuffer, {
        contentType: image.type,
        upsert: false,
      })

    if (uploadError) {
      throw uploadError
    }

    // Get public URL
    const { data: { publicUrl: originalUrl } } = supabase.storage
      .from('clothing-images')
      .getPublicUrl(`${fileName}/original.jpg`)

    // Remove background
    const backgroundRemovedUrl = await removeBackground(originalUrl)

    // Save processed image back to storage
    const bgResponse = await fetch(backgroundRemovedUrl)
    const bgArrayBuffer = await bgResponse.arrayBuffer()

    await supabase.storage
      .from('clothing-images')
      .upload(`${fileName}/processed.png`, bgArrayBuffer, {
        contentType: 'image/png',
        upsert: true,
      })

    const { data: { publicUrl: processedUrl } } = supabase.storage
      .from('clothing-images')
      .getPublicUrl(`${fileName}/processed.png`)

    // AI categorization
    const aiAttributes = await categorizeClothing(processedUrl)

    // Insert into database
    const { data: clothingItem, error: dbError } = await supabase
      .from('clothing_items')
      .insert({
        id: itemId,
        user_id: user.id,
        original_image_url: originalUrl,
        background_removed_url: processedUrl,
        category: aiAttributes.category,
        subcategory: aiAttributes.subcategory,
        colors: aiAttributes.colors,
        fabric_type: aiAttributes.fabric,
        pattern: aiAttributes.pattern,
        ...metadata,
      })
      .select()
      .single()

    if (dbError) {
      throw dbError
    }

    return NextResponse.json({
      success: true,
      item: clothingItem,
    })

  } catch (error) {
    console.error('Upload error:', error)
    return NextResponse.json(
      { error: 'Failed to upload item' },
      { status: 500 }
    )
  }
}
```

### 4. AI Service Integration

```typescript
// lib/ai/fal.ts
export async function removeBackground(imageUrl: string): Promise<string> {
  const response = await fetch('https://fal.run/fal-ai/birefnet', {
    method: 'POST',
    headers: {
      'Authorization': `Key ${process.env.FAL_API_KEY}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      image_url: imageUrl,
    }),
  })

  const result = await response.json()
  return result.image.url
}

// lib/ai/openai.ts
import OpenAI from 'openai'

const openai = new OpenAI({
  apiKey: process.env.OPENAI_API_KEY,
})

export async function categorizeClothing(imageUrl: string) {
  const response = await openai.chat.completions.create({
    model: 'gpt-4-vision-preview',
    messages: [
      {
        role: 'user',
        content: [
          {
            type: 'text',
            text: `Analyze this clothing item and return JSON with:
              - category (tops/bottoms/dresses/outerwear/shoes/accessories)
              - subcategory (e.g., t-shirt, jeans, blazer)
              - colors (array of color names)
              - fabric (cotton, denim, silk, etc.)
              - pattern (solid, striped, floral, etc.)
              Only return valid JSON.`,
          },
          {
            type: 'image_url',
            image_url: { url: imageUrl },
          },
        ],
      },
    ],
    max_tokens: 500,
  })

  const content = response.choices[0].message.content
  return JSON.parse(content || '{}')
}

// lib/ai/kwai.ts
export async function virtualTryOn(
  userPhotoUrl: string,
  clothingImageUrl: string
): Promise<string> {
  // Implement Kwai Kolors API integration
  const response = await fetch('https://api.kwai.com/kolors/tryon', {
    method: 'POST',
    headers: {
      'X-Access-Key': process.env.KWAI_ACCESS_KEY!,
      'X-Secret-Key': process.env.KWAI_SECRET_KEY!,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      user_image: userPhotoUrl,
      clothing_image: clothingImageUrl,
    }),
  })

  const result = await response.json()
  return result.output_image_url
}
```

### 5. Daily Outfit Recommendations

```typescript
// app/api/recommendations/daily/route.ts
import { NextRequest, NextResponse } from 'next/server'
import { createServerClient } from '@/lib/supabase/server'
import OpenAI from 'openai'

const openai = new OpenAI({ apiKey: process.env.OPENAI_API_KEY })

export async function GET(request: NextRequest) {
  try {
    const supabase = createServerClient()
    const { data: { user } } = await supabase.auth.getUser()

    if (!user) {
      return NextResponse.json({ error: 'Unauthorized' }, { status: 401 })
    }

    // Get user preferences
    const { data: profile } = await supabase
      .from('profiles')
      .select('*')
      .eq('id', user.id)
      .single()

    // Get all user's clothing items
    const { data: clothingItems } = await supabase
      .from('clothing_items')
      .select('*')
      .eq('user_id', user.id)

    // Get today's weather
    const weather = await fetch(
      `https://api.openweathermap.org/data/2.5/weather?q=${profile.weather_location}&appid=${process.env.WEATHER_API_KEY}`
    ).then(res => res.json())

    // Get today's calendar events
    const { data: calendarEvents } = await supabase
      .from('calendar_events')
      .select('*')
      .eq('user_id', user.id)
      .gte('event_date', new Date().toISOString())
      .lte('event_date', new Date(Date.now() + 24 * 60 * 60 * 1000).toISOString())

    // Generate recommendations using AI
    const prompt = `Based on the following context, suggest 3 outfit combinations:

Weather: ${weather.weather[0].description}, ${Math.round(weather.main.temp - 273.15)}°C

Calendar events: ${calendarEvents?.map(e => e.event_name).join(', ') || 'None'}

User preferences:
- Style: ${JSON.stringify(profile.style_preferences)}
- Preferred colors: ${profile.preferred_colors?.join(', ')}

Available clothing:
${clothingItems?.map(item => `- ${item.category}/${item.subcategory} (${item.colors?.join(', ')})`).join('\n')}

Return JSON array with 3 outfit recommendations. Each should include:
- item_ids: array of clothing item IDs
- reasoning: why this outfit works
- confidence: 0-1 score
`

    const completion = await openai.chat.completions.create({
      model: 'gpt-4',
      messages: [{ role: 'user', content: prompt }],
      response_format: { type: 'json_object' },
    })

    const recommendations = JSON.parse(completion.choices[0].message.content || '{}')

    // Store recommendations in database
    for (const rec of recommendations.outfits) {
      await supabase.from('outfit_recommendations').insert({
        user_id: user.id,
        recommended_for_date: new Date().toISOString().split('T')[0],
        weather_data: weather,
        calendar_event: calendarEvents?.[0],
        ai_reasoning: rec.reasoning,
        confidence_score: rec.confidence,
      })
    }

    return NextResponse.json({
      recommendations: recommendations.outfits,
      context: {
        weather,
        events: calendarEvents,
      },
    })

  } catch (error) {
    console.error('Recommendation error:', error)
    return NextResponse.json(
      { error: 'Failed to generate recommendations' },
      { status: 500 }
    )
  }
}
```

### 6. React Hooks for Client Components

```typescript
// hooks/useWardrobe.ts
'use client'

import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import { createClient } from '@/lib/supabase/client'

export function useWardrobe() {
  const supabase = createClient()
  const queryClient = useQueryClient()

  const { data: items, isLoading } = useQuery({
    queryKey: ['wardrobe'],
    queryFn: async () => {
      const { data, error } = await supabase
        .from('clothing_items')
        .select('*')
        .order('created_at', { ascending: false })

      if (error) throw error
      return data
    },
  })

  const uploadItem = useMutation({
    mutationFn: async (formData: FormData) => {
      const response = await fetch('/api/wardrobe/upload', {
        method: 'POST',
        body: formData,
      })
      return response.json()
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['wardrobe'] })
    },
  })

  const deleteItem = useMutation({
    mutationFn: async (itemId: string) => {
      const { error } = await supabase
        .from('clothing_items')
        .delete()
        .eq('id', itemId)

      if (error) throw error
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['wardrobe'] })
    },
  })

  return {
    items,
    isLoading,
    uploadItem,
    deleteItem,
  }
}
```

---

## Deployment

### 1. Deploy to Vercel
```bash
# Install Vercel CLI
npm i -g vercel

# Link project
vercel link

# Set environment variables
vercel env add NEXT_PUBLIC_SUPABASE_URL
vercel env add NEXT_PUBLIC_SUPABASE_ANON_KEY
# ... (add all env vars)

# Deploy
vercel --prod
```

### 2. Set up Vercel Cron Jobs
```typescript
// app/api/cron/daily-recommendations/route.ts
import { NextRequest, NextResponse } from 'next/server'

export async function GET(request: NextRequest) {
  // Verify cron secret
  const authHeader = request.headers.get('authorization')
  if (authHeader !== `Bearer ${process.env.CRON_SECRET}`) {
    return NextResponse.json({ error: 'Unauthorized' }, { status: 401 })
  }

  // Generate recommendations for all active users
  // ... implementation

  return NextResponse.json({ success: true })
}
```

```json
// vercel.json
{
  "crons": [
    {
      "path": "/api/cron/daily-recommendations",
      "schedule": "0 7 * * *"
    }
  ]
}
```

---

## Testing Strategy

### 1. Unit Tests
```bash
npm install -D vitest @testing-library/react @testing-library/jest-dom
```

### 2. E2E Tests
```bash
npm install -D @playwright/test
```

### 3. API Testing
```bash
npm install -D @supabase/supabase-js
# Test database queries
```

---

## Monitoring

### 1. Vercel Analytics
- Enable in Vercel dashboard
- Track Core Web Vitals

### 2. Error Tracking
```bash
npm install @sentry/nextjs
```

### 3. User Analytics
```bash
npm install posthog-js
```

---

## Next Steps

1. Follow the setup steps above
2. Implement Phase 1 (Foundation)
3. Test authentication flow
4. Build wardrobe upload feature
5. Integrate AI services
6. Deploy to staging
7. Collect user feedback
8. Iterate and improve

---

**Ready to start building?** Begin with Phase 1 from the main architecture plan!
