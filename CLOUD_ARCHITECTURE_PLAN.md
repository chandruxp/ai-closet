# AI Closet - Cloud Architecture Plan
**Vercel + Supabase Implementation**

---

## 1. Executive Summary

This document outlines the architecture and development plan for transforming AI Closet into a cloud-based web application using:
- **Vercel**: Frontend hosting, serverless API routes, edge functions
- **Supabase**: PostgreSQL database, authentication, storage, real-time subscriptions

---

## 2. System Architecture

### 2.1 High-Level Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Client Layer (Vercel)                     │
│  ┌────────────────────────────────────────────────────────┐ │
│  │  Next.js 14+ App (App Router)                          │ │
│  │  - React Server Components                              │ │
│  │  - Client Components (Interactive UI)                   │ │
│  │  - TailwindCSS + shadcn/ui                             │ │
│  └────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────┐
│              API Layer (Vercel Serverless)                   │
│  ┌────────────────────────────────────────────────────────┐ │
│  │  /api/auth/*         - Authentication endpoints        │ │
│  │  /api/wardrobe/*     - Clothing CRUD operations        │ │
│  │  /api/outfits/*      - Outfit management               │ │
│  │  /api/ai/*           - AI service proxies              │ │
│  │  /api/recommendations/* - Outfit suggestions           │ │
│  │  /api/analytics/*    - Usage tracking & insights       │ │
│  │  /api/calendar/*     - Event integration               │ │
│  │  /api/social/*       - Social features                 │ │
│  └────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────┐
│            Backend Services (Supabase)                       │
│  ┌──────────────┬──────────────┬──────────────────────────┐│
│  │ PostgreSQL   │ Auth         │ Storage (S3-compatible)  ││
│  │ - Users      │ - Email/Pass │ - clothing_images/       ││
│  │ - Clothing   │ - OAuth      │ - outfit_images/         ││
│  │ - Outfits    │ - Sessions   │ - user_photos/           ││
│  │ - Analytics  │ - RLS        │ - tryon_results/         ││
│  └──────────────┴──────────────┴──────────────────────────┘│
└─────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────┐
│            External AI Services                              │
│  - OpenAI (GPT-4 Vision) - Clothing categorization          │
│  - fal.ai (Birefnet) - Background removal                   │
│  - Kwai Kolors - Virtual try-on                             │
│  - Weather API - Daily outfit suggestions                   │
│  - Calendar API - Event-based recommendations               │
└─────────────────────────────────────────────────────────────┘
```

### 2.2 Technology Stack

**Frontend:**
- Next.js 14+ (App Router)
- React 18+
- TypeScript
- TailwindCSS
- shadcn/ui components
- React Query (data fetching)
- Zustand (client state)

**Backend:**
- Vercel Serverless Functions
- Supabase Client SDK
- Supabase Realtime
- Supabase Storage

**Database:**
- PostgreSQL (via Supabase)
- Row Level Security (RLS)

**Authentication:**
- Supabase Auth
- OAuth providers (Google, Apple)
- Email/Password

**AI Services:**
- OpenAI API (GPT-4 Vision)
- fal.ai (Background removal)
- Kwai Kolors (Virtual try-on)

---

## 3. Database Schema (Supabase PostgreSQL)

### 3.1 Core Tables

```sql
-- Users table (extends Supabase auth.users)
CREATE TABLE public.profiles (
  id UUID REFERENCES auth.users PRIMARY KEY,
  email TEXT UNIQUE NOT NULL,
  full_name TEXT,
  avatar_url TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),

  -- Style preferences from onboarding
  body_type TEXT,
  preferred_colors TEXT[],
  favorite_brands TEXT[],
  style_icons TEXT[],
  style_preferences JSONB,

  -- Settings
  sustainability_goals JSONB,
  calendar_connected BOOLEAN DEFAULT false,
  weather_location TEXT,

  -- Credits system
  credits INTEGER DEFAULT 50,
  total_credits_purchased INTEGER DEFAULT 0
);

-- Clothing items
CREATE TABLE public.clothing_items (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,

  -- Images
  original_image_url TEXT NOT NULL,
  background_removed_url TEXT,
  thumbnail_url TEXT,

  -- AI-detected attributes
  category TEXT NOT NULL, -- tops, bottoms, dresses, outerwear, shoes, accessories
  subcategory TEXT, -- t-shirt, jeans, blazer, etc.
  colors TEXT[], -- extracted by AI
  fabric_type TEXT, -- cotton, denim, silk, etc.
  pattern TEXT, -- solid, striped, floral, etc.

  -- User-provided metadata
  brand TEXT,
  purchase_date DATE,
  purchase_price DECIMAL(10,2),
  purchase_receipt_url TEXT,
  store_url TEXT,

  -- Organization
  tags TEXT[], -- custom user tags
  season TEXT[], -- spring, summer, fall, winter
  occasion TEXT[], -- casual, work, formal, party, sports

  -- Analytics
  wear_count INTEGER DEFAULT 0,
  last_worn_date DATE,
  times_recommended INTEGER DEFAULT 0,

  -- Timestamps
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Outfits
CREATE TABLE public.outfits (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,

  name TEXT,
  description TEXT,
  image_url TEXT NOT NULL,

  -- Outfit metadata
  tags TEXT[],
  season TEXT[],
  occasion TEXT[],

  -- Analytics
  wear_count INTEGER DEFAULT 0,
  last_worn_date DATE,
  average_rating DECIMAL(3,2),

  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Junction table for outfit items
CREATE TABLE public.outfit_items (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  outfit_id UUID REFERENCES public.outfits(id) ON DELETE CASCADE,
  clothing_item_id UUID REFERENCES public.clothing_items(id) ON DELETE CASCADE,

  -- Canvas positioning (from current app)
  position_x DECIMAL(10,2),
  position_y DECIMAL(10,2),
  scale DECIMAL(5,2),
  rotation DECIMAL(5,2),
  z_index INTEGER,

  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),

  UNIQUE(outfit_id, clothing_item_id)
);

-- Outfit recommendations
CREATE TABLE public.outfit_recommendations (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
  outfit_id UUID REFERENCES public.outfits(id) ON DELETE SET NULL,

  -- Context
  recommended_for_date DATE,
  weather_data JSONB, -- temp, conditions, etc.
  calendar_event JSONB, -- event name, type, time
  user_mood TEXT,

  -- AI reasoning
  ai_reasoning TEXT,
  confidence_score DECIMAL(3,2),

  -- User feedback
  user_feedback TEXT, -- accepted, rejected, modified
  user_rating INTEGER, -- 1-5
  user_notes TEXT,

  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Virtual try-on sessions
CREATE TABLE public.tryon_sessions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,

  -- Input
  user_photo_url TEXT NOT NULL,
  clothing_item_id UUID REFERENCES public.clothing_items(id) ON DELETE SET NULL,
  outfit_id UUID REFERENCES public.outfits(id) ON DELETE SET NULL,
  external_item_url TEXT, -- for "discover & try" feature

  -- Output
  result_image_url TEXT,
  processing_status TEXT, -- pending, processing, completed, failed
  error_message TEXT,

  -- Credits
  credits_used INTEGER DEFAULT 1,

  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  completed_at TIMESTAMP WITH TIME ZONE
);

-- Calendar events
CREATE TABLE public.calendar_events (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,

  event_name TEXT NOT NULL,
  event_type TEXT, -- meeting, date, party, travel, etc.
  event_date TIMESTAMP WITH TIME ZONE NOT NULL,
  event_location TEXT,

  -- Outfit planning
  planned_outfit_id UUID REFERENCES public.outfits(id) ON DELETE SET NULL,
  outfit_notes TEXT,

  -- Integration metadata
  external_calendar_id TEXT,
  external_event_id TEXT,
  calendar_provider TEXT, -- google, apple, outlook

  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Social sharing
CREATE TABLE public.social_posts (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,

  outfit_id UUID REFERENCES public.outfits(id) ON DELETE CASCADE,
  caption TEXT,
  image_url TEXT NOT NULL,

  -- Visibility
  visibility TEXT DEFAULT 'friends', -- public, friends, private

  -- Engagement
  likes_count INTEGER DEFAULT 0,
  comments_count INTEGER DEFAULT 0,

  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Social feedback (votes/comments from friends)
CREATE TABLE public.social_feedback (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  post_id UUID REFERENCES public.social_posts(id) ON DELETE CASCADE,
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,

  feedback_type TEXT, -- like, comment, suggestion
  comment_text TEXT,
  suggested_changes JSONB,

  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Analytics - wear tracking
CREATE TABLE public.wear_history (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,

  clothing_item_id UUID REFERENCES public.clothing_items(id) ON DELETE CASCADE,
  outfit_id UUID REFERENCES public.outfits(id) ON DELETE SET NULL,

  worn_date DATE NOT NULL,
  occasion TEXT,
  notes TEXT,

  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Shopping suggestions
CREATE TABLE public.shopping_suggestions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,

  -- AI suggestion
  suggested_category TEXT,
  suggested_color TEXT[],
  suggested_style TEXT,
  reasoning TEXT,

  -- Product links
  product_name TEXT,
  product_url TEXT,
  product_image_url TEXT,
  product_price DECIMAL(10,2),
  store_name TEXT,

  -- User action
  user_action TEXT, -- viewed, purchased, dismissed

  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Credits transactions
CREATE TABLE public.credit_transactions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,

  amount INTEGER NOT NULL, -- positive for purchase, negative for usage
  transaction_type TEXT, -- purchase, tryon_usage, bonus
  description TEXT,

  -- Payment info (if purchase)
  stripe_payment_id TEXT,
  amount_paid DECIMAL(10,2),

  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

### 3.2 Indexes for Performance

```sql
-- User lookups
CREATE INDEX idx_profiles_email ON public.profiles(email);

-- Clothing queries
CREATE INDEX idx_clothing_user_id ON public.clothing_items(user_id);
CREATE INDEX idx_clothing_category ON public.clothing_items(category);
CREATE INDEX idx_clothing_tags ON public.clothing_items USING GIN(tags);
CREATE INDEX idx_clothing_created_at ON public.clothing_items(created_at DESC);

-- Outfit queries
CREATE INDEX idx_outfits_user_id ON public.outfits(user_id);
CREATE INDEX idx_outfits_tags ON public.outfits USING GIN(tags);

-- Recommendations
CREATE INDEX idx_recommendations_user_date ON public.outfit_recommendations(user_id, recommended_for_date);
CREATE INDEX idx_recommendations_created ON public.outfit_recommendations(created_at DESC);

-- Calendar
CREATE INDEX idx_calendar_user_date ON public.calendar_events(user_id, event_date);

-- Social
CREATE INDEX idx_social_posts_user ON public.social_posts(user_id, created_at DESC);
CREATE INDEX idx_social_feedback_post ON public.social_feedback(post_id);

-- Wear history
CREATE INDEX idx_wear_history_user_date ON public.wear_history(user_id, worn_date DESC);
```

### 3.3 Row Level Security (RLS) Policies

```sql
-- Enable RLS on all tables
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.clothing_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.outfits ENABLE ROW LEVEL SECURITY;
-- ... (enable for all tables)

-- Profiles: Users can only read/update their own profile
CREATE POLICY "Users can view own profile" ON public.profiles
  FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update own profile" ON public.profiles
  FOR UPDATE USING (auth.uid() = id);

-- Clothing items: Users can only manage their own items
CREATE POLICY "Users can view own clothing" ON public.clothing_items
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own clothing" ON public.clothing_items
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own clothing" ON public.clothing_items
  FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can delete own clothing" ON public.clothing_items
  FOR DELETE USING (auth.uid() = user_id);

-- Similar policies for outfits, recommendations, etc.
```

---

## 4. API Architecture (Vercel Serverless Functions)

### 4.1 API Route Structure

```
/app/api/
├── auth/
│   ├── signup/route.ts
│   ├── login/route.ts
│   ├── logout/route.ts
│   └── session/route.ts
│
├── onboarding/
│   ├── quiz/route.ts
│   └── preferences/route.ts
│
├── wardrobe/
│   ├── items/
│   │   ├── route.ts (GET all, POST new)
│   │   └── [id]/route.ts (GET, PATCH, DELETE)
│   ├── upload/route.ts
│   └── sync-receipts/route.ts
│
├── ai/
│   ├── categorize/route.ts (OpenAI)
│   ├── remove-background/route.ts (fal.ai)
│   └── tryon/route.ts (Kwai Kolors)
│
├── outfits/
│   ├── route.ts (GET all, POST new)
│   ├── [id]/route.ts (GET, PATCH, DELETE)
│   └── recommendations/route.ts
│
├── recommendations/
│   ├── daily/route.ts
│   ├── weather/route.ts
│   ├── event/route.ts
│   └── feedback/route.ts
│
├── shopping/
│   ├── suggestions/route.ts
│   └── integrations/
│       └── [platform]/route.ts
│
├── analytics/
│   ├── wear-frequency/route.ts
│   ├── underused/route.ts
│   └── sustainability/route.ts
│
├── calendar/
│   ├── events/route.ts
│   ├── sync/route.ts
│   └── outfit-plan/route.ts
│
├── social/
│   ├── posts/route.ts
│   ├── feed/route.ts
│   └── feedback/route.ts
│
└── credits/
    ├── balance/route.ts
    └── purchase/route.ts
```

### 4.2 Key API Endpoints

#### Authentication & Onboarding
```typescript
// POST /api/auth/signup
{
  email: string,
  password: string,
  fullName: string
}

// POST /api/onboarding/preferences
{
  bodyType: string,
  preferredColors: string[],
  favoriteBrands: string[],
  styleIcons: string[],
  stylePreferences: object
}
```

#### Wardrobe Management
```typescript
// POST /api/wardrobe/upload
FormData {
  image: File,
  metadata?: {
    brand?: string,
    purchaseDate?: string,
    price?: number
  }
}

// Response
{
  itemId: string,
  originalImageUrl: string,
  backgroundRemovedUrl: string,
  aiAttributes: {
    category: string,
    subcategory: string,
    colors: string[],
    fabric: string,
    pattern: string
  }
}

// GET /api/wardrobe/items?category=tops&season=summer
// Returns filtered clothing items
```

#### AI Services (Proxied)
```typescript
// POST /api/ai/categorize
{
  imageUrl: string
}

// Response
{
  category: string,
  subcategory: string,
  colors: string[],
  fabric: string,
  pattern: string,
  confidence: number
}

// POST /api/ai/tryon
{
  userPhotoUrl: string,
  clothingItemId?: string,
  outfitId?: string,
  externalItemUrl?: string
}

// Response (streaming)
{
  sessionId: string,
  status: 'processing',
  progress: number
}
```

#### Outfit Recommendations
```typescript
// GET /api/recommendations/daily?date=2024-01-15
{
  recommendations: [
    {
      outfitId: string,
      items: ClothingItem[],
      reasoning: string,
      confidenceScore: number,
      context: {
        weather: {...},
        calendarEvents: [...],
        suggestedMood: string
      }
    }
  ]
}

// POST /api/recommendations/feedback
{
  recommendationId: string,
  feedback: 'accepted' | 'rejected' | 'modified',
  rating?: number,
  notes?: string
}
```

#### Analytics
```typescript
// GET /api/analytics/wear-frequency
{
  period: 'week' | 'month' | 'year',
  data: {
    totalWears: number,
    itemsWorn: number,
    itemsUnused: number,
    mostWornItems: [...],
    leastWornItems: [...],
    wearByCategory: {...}
  }
}

// GET /api/analytics/sustainability
{
  costPerWear: number,
  sustainabilityScore: number,
  fastFashionPercentage: number,
  recommendations: string[]
}
```

---

## 5. Feature Implementation Plan

### Phase 1: Foundation (Week 1-2)
- [x] Set up Vercel project with Next.js 14
- [x] Initialize Supabase project
- [x] Create database schema and RLS policies
- [x] Set up authentication flow
- [x] Configure Supabase Storage buckets
- [x] Build basic UI layout with navigation

### Phase 2: User Onboarding (Week 3)
- [x] Design onboarding quiz UI
- [x] Implement style preference collection
- [x] Create user profile management
- [x] Build body type and color preference input
- [x] Store onboarding data in Supabase

### Phase 3: Smart Wardrobe (Week 4-5)
- [x] Build image upload flow
- [x] Integrate background removal (fal.ai)
- [x] Implement AI categorization (OpenAI)
- [x] Create clothing item CRUD operations
- [x] Build filtering and search UI
- [x] Implement receipt sync (future: OCR)

### Phase 4: Outfit Recommendations (Week 6-7)
- [x] Integrate weather API
- [x] Build recommendation engine
- [x] Create daily outfit suggestion UI
- [x] Implement feedback collection
- [x] Build AI learning pipeline
- [x] Create mood-based recommendations

### Phase 5: Shopping Integration (Week 8)
- [x] Build product suggestion algorithm
- [x] Integrate e-commerce APIs
- [x] Create shopping UI
- [x] Implement "complete the look" feature
- [x] Add price tracking

### Phase 6: Analytics & Sustainability (Week 9)
- [x] Build wear tracking system
- [x] Create analytics dashboard
- [x] Implement sustainability scoring
- [x] Build underused items alerts
- [x] Create rotation recommendations

### Phase 7: Calendar Integration (Week 10)
- [x] Integrate Google Calendar API
- [x] Build event-based outfit planning
- [x] Create outfit scheduling UI
- [x] Implement travel packing lists
- [x] Add outfit history timeline

### Phase 8: Social Features (Week 11-12)
- [x] Build social feed UI
- [x] Implement outfit sharing
- [x] Create voting/feedback system
- [x] Build friend connections
- [x] Integrate with social media APIs
- [x] Create style reels/shorts feature

### Phase 9: Virtual Stylist (Week 13)
- [x] Build chat interface
- [x] Integrate AI stylist chatbot
- [x] Create consultation booking system
- [x] Implement premium tier
- [x] Build stylist dashboard

### Phase 10: Polish & Launch (Week 14-15)
- [x] Performance optimization
- [x] Mobile responsiveness
- [x] SEO optimization
- [x] User testing
- [x] Bug fixes
- [x] Documentation
- [x] Launch preparation

---

## 6. Data Flow Examples

### 6.1 Adding a Clothing Item

```
User uploads image
    ↓
Next.js client uploads to Supabase Storage
    ↓
Returns storage URL
    ↓
Client calls /api/ai/remove-background
    ↓
Vercel function calls fal.ai API
    ↓
Stores processed image in Supabase Storage
    ↓
Client calls /api/ai/categorize
    ↓
Vercel function calls OpenAI Vision API
    ↓
Returns AI attributes
    ↓
Client calls /api/wardrobe/items (POST)
    ↓
Vercel function inserts into Supabase
    ↓
Returns created item to client
```

### 6.2 Daily Outfit Recommendation

```
Cron job triggers /api/recommendations/daily
    ↓
Function fetches user preferences from Supabase
    ↓
Fetches user's clothing items
    ↓
Calls weather API for location
    ↓
Fetches calendar events for today
    ↓
Calls OpenAI to generate outfit combinations
    ↓
Stores recommendations in database
    ↓
Sends push notification to user
    ↓
User provides feedback
    ↓
Feedback stored for ML training
```

---

## 7. Security & Privacy

### 7.1 Authentication
- Email/password with Supabase Auth
- OAuth (Google, Apple)
- Session management with JWTs
- Refresh token rotation

### 7.2 Data Protection
- Row Level Security on all tables
- Encrypted storage of sensitive data
- API key protection (server-side only)
- Rate limiting on AI endpoints

### 7.3 Image Storage
- Private buckets with signed URLs
- Image optimization and CDN
- Automatic thumbnail generation
- Expiring URLs for shared content

---

## 8. Cost Optimization

### 8.1 Vercel
- Edge functions for fast responses
- ISR for static pages
- Image optimization
- Estimated: $20-50/month for starter tier

### 8.2 Supabase
- Efficient queries with indexes
- Database connection pooling
- Storage CDN caching
- Estimated: $25/month for Pro tier

### 8.3 AI Services
- Background removal: $0.002/image
- Categorization: $0.002/image
- Virtual try-on: $0.10/session
- Monthly estimate for 1000 users: $300-500

### 8.4 Revenue Model
- Freemium: 50 credits free
- Credit packs: $10 for 50 credits
- Premium subscription: $9.99/month
- Virtual stylist: $25/session

---

## 9. Scalability Considerations

### 9.1 Database
- Partitioning for large tables (wear_history)
- Archived data after 2 years
- Read replicas for analytics

### 9.2 Caching
- Redis for session data
- CDN for images
- React Query for client caching

### 9.3 Background Jobs
- Vercel Cron for daily recommendations
- Queue system for AI processing
- Batch operations for analytics

---

## 10. Monitoring & Analytics

- Vercel Analytics for performance
- Supabase Dashboard for database metrics
- PostHog/Mixpanel for user analytics
- Sentry for error tracking
- Custom analytics dashboard for business metrics

---

## 11. Development Workflow

### 11.1 Environment Setup
```bash
# Local development
npm run dev  # Next.js on localhost:3000

# Environment variables
NEXT_PUBLIC_SUPABASE_URL=
NEXT_PUBLIC_SUPABASE_ANON_KEY=
SUPABASE_SERVICE_ROLE_KEY=
OPENAI_API_KEY=
FAL_API_KEY=
KWAI_ACCESS_KEY=
KWAI_SECRET_KEY=
```

### 11.2 Git Workflow
- Feature branches: `feature/outfit-recommendations`
- PR reviews required
- Automated testing with GitHub Actions
- Staging deployment on Vercel

### 11.3 Deployment
- Automatic deploys from main branch
- Preview deployments for PRs
- Database migrations via Supabase CLI
- Rollback strategy

---

## 12. Success Metrics

### 12.1 User Engagement
- Daily active users (DAU)
- Average session duration
- Outfits created per user
- Recommendation acceptance rate

### 12.2 Business Metrics
- Credit purchase conversion rate
- Premium subscription rate
- Average revenue per user (ARPU)
- Customer lifetime value (LTV)

### 12.3 Technical Metrics
- API response times (< 200ms)
- Error rate (< 0.1%)
- Database query performance
- Image load times

---

## 13. Future Enhancements

- Mobile app (React Native) with shared backend
- AR try-on with device camera
- AI-generated outfit collages
- Collaborative closets for couples/families
- Clothing resale marketplace
- Personal style evolution timeline
- Outfit of the day challenges
- Integration with smart mirrors

---

## 14. Risk Mitigation

### 14.1 Technical Risks
- **AI API downtime**: Implement fallbacks and caching
- **Database limits**: Monitor usage, plan for scaling
- **Image storage costs**: Implement compression and cleanup

### 14.2 Business Risks
- **Low user adoption**: A/B testing, user feedback loops
- **High AI costs**: Credit system, usage limits
- **Competition**: Unique features (combined wardrobe + try-on)

### 14.3 Legal Risks
- Privacy compliance (GDPR, CCPA)
- Terms of service for AI-generated content
- Image rights and user content ownership

---

## 15. Next Steps

1. **Set up infrastructure** (Week 1)
   - Create Vercel project
   - Initialize Supabase
   - Run database migrations

2. **Build MVP** (Week 2-4)
   - Authentication
   - Basic wardrobe management
   - Simple outfit creation

3. **Add AI features** (Week 5-7)
   - Background removal
   - Auto-categorization
   - Basic recommendations

4. **Beta testing** (Week 8-10)
   - Invite 50-100 users
   - Collect feedback
   - Iterate quickly

5. **Public launch** (Week 11-12)
   - Marketing campaign
   - Monitor metrics
   - Scale infrastructure

---

**Document Version**: 1.0
**Last Updated**: 2025-12-03
**Author**: AI Closet Team
