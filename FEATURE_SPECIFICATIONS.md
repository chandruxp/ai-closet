# AI Closet - Feature Specifications
**Detailed Requirements for Each Feature**

---

## 1. User Profile & Onboarding

### 1.1 Onboarding Quiz Flow

**Pages:**
1. Welcome Screen
2. Body Type Selection
3. Color Preferences
4. Style Icons
5. Brand Preferences
6. Complete Profile

**Data Model:**
```typescript
interface OnboardingQuiz {
  bodyType: 'petite' | 'tall' | 'athletic' | 'curvy' | 'plus-size'
  skinTone: 'fair' | 'light' | 'medium' | 'tan' | 'deep'
  preferredColors: string[] // hex codes or names
  avoidColors: string[]
  styleIcons: string[] // names or references
  favoriteBrands: string[]
  styleKeywords: string[] // 'minimalist', 'bohemian', 'classic', etc.
  occasionFrequency: {
    casual: number // 1-10
    work: number
    formal: number
    athletic: number
  }
}
```

**AI Learning:**
- Use quiz responses to seed recommendation algorithm
- Store as JSONB in profiles.style_preferences
- Update continuously based on user feedback

**UI Components:**
- Multi-step progress indicator
- Image-based selection (for body types, colors)
- Search + tag input (for brands, style icons)
- Slider inputs (for occasion frequency)

### 1.2 User Profile Management

**Editable Fields:**
- Personal info (name, email, avatar)
- Body measurements (optional)
- Style preferences (can update quiz)
- Sustainability goals
- Location (for weather)
- Calendar integration status

**API Endpoints:**
```typescript
GET  /api/profile
PUT  /api/profile
POST /api/profile/avatar
GET  /api/profile/style-analysis
```

---

## 2. Smart Wardrobe Digitization

### 2.1 Image Recognition Pipeline

**Flow:**
```
User uploads image
    ↓
Resize/optimize (client-side)
    ↓
Upload to Supabase Storage
    ↓
Background removal (fal.ai Birefnet)
    ↓
AI tagging (OpenAI GPT-4 Vision)
    ↓
Save processed image + metadata
    ↓
Show to user for confirmation/editing
```

**AI Tagging Output:**
```typescript
interface AITagging {
  category: 'tops' | 'bottoms' | 'dresses' | 'outerwear' | 'shoes' | 'accessories'
  subcategory: string // 't-shirt', 'jeans', 'sneakers', etc.
  colors: {
    primary: string
    secondary: string[]
  }
  fabric: string // 'cotton', 'denim', 'wool', 'polyester', etc.
  pattern: string // 'solid', 'striped', 'floral', 'plaid', etc.
  style: string[] // 'casual', 'formal', 'streetwear', etc.
  confidence: number // 0-1
}
```

**Error Handling:**
- If AI confidence < 0.7, flag for manual review
- Allow user to correct all AI suggestions
- Learn from corrections to improve future tagging

### 2.2 Receipt Sync

**Supported Sources:**
- Email forwarding (receipt parser)
- Upload receipt image (OCR)
- Manual link paste

**Extracted Data:**
```typescript
interface ReceiptData {
  store: string
  purchaseDate: Date
  price: number
  itemName: string
  itemImage?: string // if available
  orderNumber: string
}
```

**Implementation:**
- Email parser: Use services like Mailparser or custom Gmail API
- OCR: Google Cloud Vision API or Tesseract
- Link scraper: Puppeteer for product pages

### 2.3 Bulk Upload

**Features:**
- Multi-file selection
- Drag-and-drop interface
- Progress tracking
- Batch AI processing
- Queue management

**UI:**
```
┌─────────────────────────────────────┐
│ Drag & Drop Images Here             │
│ or click to browse                  │
│                                     │
│ ┌────┐ ┌────┐ ┌────┐               │
│ │img1│ │img2│ │img3│ Processing... │
│ └────┘ └────┘ └────┘               │
│                                     │
│ 5/10 items processed                │
│ ████████░░░░░░░░░░░░ 50%           │
└─────────────────────────────────────┘
```

---

## 3. Outfit Recommendations

### 3.1 Daily Recommendations

**Context Gathering:**
```typescript
interface RecommendationContext {
  date: Date
  weather: {
    temperature: number // Celsius
    condition: string // 'sunny', 'rainy', 'cloudy', etc.
    humidity: number
    windSpeed: number
  }
  calendarEvents: {
    name: string
    type: string // 'meeting', 'date', 'workout', etc.
    time: string
    duration: number // minutes
  }[]
  userMood?: string // optional user input
  lastWornOutfits: Outfit[] // avoid repetition
}
```

**Recommendation Algorithm:**
1. Filter clothing by weather appropriateness
2. Filter by calendar event type
3. Check wear history (avoid recent items)
4. Apply style preferences
5. Generate 3-5 combinations
6. Rank by confidence score

**AI Prompt Template:**
```
Generate outfit recommendations for:
- Date: {date}
- Weather: {temp}°C, {condition}
- Events: {events}
- Mood: {mood}
- User style: {stylePreferences}

Available items:
{clothingItemsList}

Recently worn:
{recentOutfits}

Return 3 outfits with reasoning.
```

### 3.2 Feedback Loop

**User Actions:**
- ✅ Accept recommendation → wear outfit
- 👍/👎 Like/dislike without wearing
- ✏️ Modify and save as new outfit
- ❌ Dismiss

**Learning System:**
```typescript
interface FeedbackData {
  recommendationId: string
  action: 'accepted' | 'liked' | 'disliked' | 'modified' | 'dismissed'
  modifications?: {
    addedItems: string[]
    removedItems: string[]
  }
  rating?: number // 1-5
  notes?: string
}
```

**ML Training:**
- Store all feedback in database
- Periodic batch job to update user preferences
- Use collaborative filtering for cross-user insights
- A/B test recommendation algorithms

### 3.3 Special Occasion Planning

**Occasion Types:**
- Job interview
- First date
- Wedding guest
- Travel (by climate)
- Holiday party
- Photoshoot

**Enhanced Prompts:**
```typescript
const occasionPrompts = {
  'job-interview': 'Professional, polished, not flashy. Conservative colors.',
  'first-date': 'Flattering, comfortable, shows personality. Balance casual/dressy.',
  'wedding-guest': 'Elegant but not attention-stealing. Check dress code.',
  // ...
}
```

---

## 4. Shopping & Integration

### 4.1 Wardrobe Gap Analysis

**Algorithm:**
```typescript
function analyzeWardrobeGaps(items: ClothingItem[]): GapAnalysis {
  // Count by category
  const counts = countByCategory(items)

  // Identify underrepresented categories
  const gaps = {
    categories: findGaps(counts),
    colors: analyzeColorGaps(items),
    occasions: analyzeOccasionGaps(items),
    seasons: analyzeSeasonalGaps(items),
  }

  // Generate suggestions
  return generateSuggestions(gaps, userPreferences)
}
```

**Example Output:**
```typescript
{
  gaps: [
    {
      category: 'blazers',
      reason: 'You have many work events but only 1 blazer',
      priority: 'high',
      suggestions: [...]
    },
    {
      category: 'summer-dresses',
      reason: 'Summer is coming and you have limited options',
      priority: 'medium',
      suggestions: [...]
    }
  ]
}
```

### 4.2 E-commerce Integration

**Supported Platforms:**
- Shopify (API)
- Amazon (Product Advertising API)
- ASOS (API)
- Zara (web scraping)
- Custom affiliate links

**Product Matching:**
```typescript
interface ProductSuggestion {
  name: string
  brand: string
  price: number
  imageUrl: string
  productUrl: string
  affiliateUrl?: string
  matchReason: string
  matchScore: number // 0-1
  category: string
  colors: string[]
  similarToOwned?: string[] // IDs of user's items
}
```

**Revenue Model:**
- Affiliate commissions (5-10%)
- Premium feature: priority suggestions
- Sponsored placements (clearly labeled)

### 4.3 "Complete the Look" Feature

**When User Views an Outfit:**
- Identify missing complementary items
- Suggest shoes, accessories, outerwear
- Show "Buy Similar" for items they don't own

**Algorithm:**
```typescript
function completeTheLook(outfit: Outfit): ProductSuggestion[] {
  const ownedItems = outfit.items
  const missing = identifyMissingPieces(ownedItems)

  // E.g., has dress but no jacket, shoes, or bag
  return missing.map(category =>
    findMatchingProducts(category, outfit.style, outfit.colors)
  )
}
```

### 4.4 Price Tracking

**Features:**
- Save items to wishlist
- Get alerts when price drops
- Track price history
- Compare across retailers

**Implementation:**
- Cron job to check prices daily
- Store in `price_history` table
- Email/push notifications for drops > 15%

---

## 5. Sustainability & Analytics

### 5.1 Wear Frequency Tracking

**Automatic Tracking:**
- Log when user selects outfit from recommendations
- Manual logging via calendar view

**Manual Logging:**
```
Calendar View
┌─────────────────────────────┐
│ Monday, Jan 15              │
│ ┌─────────────────────────┐ │
│ │ Outfit worn today:      │ │
│ │ [Select from closet]    │ │
│ │ or                      │ │
│ │ [Quick log item]        │ │
│ └─────────────────────────┘ │
└─────────────────────────────┘
```

**Metrics:**
```typescript
interface WearMetrics {
  totalWears: number
  averageWearsPerItem: number
  mostWornItems: ClothingItem[]
  leastWornItems: ClothingItem[]
  wearsByCategory: Record<string, number>
  wearsByOccasion: Record<string, number>
  unusedItems: ClothingItem[] // never worn
  underusedItems: ClothingItem[] // < 2 wears in 6 months
}
```

### 5.2 Sustainability Scoring

**Cost Per Wear:**
```typescript
function calculateCostPerWear(item: ClothingItem): number {
  if (item.wear_count === 0) return item.purchase_price || 0
  return (item.purchase_price || 0) / item.wear_count
}
```

**Sustainability Score (0-100):**
```typescript
function calculateSustainabilityScore(profile: Profile): number {
  let score = 50 // baseline

  // Factors that increase score:
  + (averageCostPerWear < 5) ? 10 : 0
  + (unusedItemsPercent < 10) ? 15 : 0
  + (fastFashionPercent < 30) ? 15 : 0
  + (secondHandPercent > 20) ? 10 : 0

  // Factors that decrease score:
  - (newItemsPerMonth > 5) ? 10 : 0
  - (unusedItemsPercent > 30) ? 15 : 0

  return Math.max(0, Math.min(100, score))
}
```

**Dashboard Widgets:**
- Sustainability score with trend
- Cost per wear leaderboard
- Unused items alert
- Fast fashion percentage
- Recommendations to improve score

### 5.3 Sustainability Goals

**Goal Types:**
```typescript
interface SustainabilityGoal {
  type: 'reduce-purchases' | 'increase-wear-frequency' | 'reduce-fast-fashion' | 'cost-per-wear'
  target: number
  timeframe: 'month' | 'quarter' | 'year'
  startDate: Date
  progress: number
  completed: boolean
}
```

**Gamification:**
- Badges for milestones
- Challenges (e.g., "30-day outfit rotation")
- Leaderboard (optional, anonymous)
- Share achievements to social

---

## 6. Virtual Stylist

### 6.1 AI Chatbot Stylist

**Conversation Flow:**
```
User: "I have a job interview next week, what should I wear?"

AI: "Great! Let me help you prepare. Can you tell me:
     1. What industry is the job in?
     2. What's the company culture like? (formal/casual)
     3. What colors do you feel most confident in?"

User: "Tech startup, casual culture, I like blue and gray"

AI: "Perfect! Based on your wardrobe, here are 3 options:
     [Shows outfits with reasoning]

     I also noticed you don't have business casual shoes.
     Would you like some recommendations?"
```

**Capabilities:**
- Answer style questions
- Suggest outfits for specific events
- Explain fashion rules
- Give personalized tips
- Product recommendations
- Packing lists for travel

**Implementation:**
- OpenAI Assistant API with custom instructions
- Access to user's wardrobe data
- Function calling for outfit creation
- Memory of conversation context

### 6.2 Human Stylist Consultations

**Tiers:**
- **Free**: AI chatbot only
- **Premium ($9.99/mo)**: 1 video call/month + priority AI
- **VIP ($49/mo)**: Unlimited chat + 4 video calls/month

**Booking System:**
- Calendar integration (Cal.com or Calendly)
- Video calls via Zoom or custom WebRTC
- Pre-consultation questionnaire
- Post-consultation outfit board

**Stylist Dashboard:**
- View client's full wardrobe
- Create outfit boards
- Add notes and recommendations
- Track client progress

---

## 7. Calendar & Event Integration

### 7.1 Calendar Sync

**Supported Calendars:**
- Google Calendar (OAuth)
- Apple Calendar (iCloud API)
- Outlook (Microsoft Graph API)

**Event Analysis:**
```typescript
interface EventAnalysis {
  eventName: string
  detectedType: 'meeting' | 'date' | 'workout' | 'travel' | 'party' | 'other'
  suggestedDressCode: 'casual' | 'business-casual' | 'business-formal' | 'athletic' | 'cocktail'
  confidence: number
  reasoning: string
}
```

**Auto-Detection Rules:**
- Keywords: "meeting" → business, "gym" → athletic, "dinner" → casual-dressy
- Location: "office" → business, "home" → casual
- Time: early morning → casual, evening → potentially formal
- Attendees: many people → more formal

### 7.2 Outfit Planning

**Features:**
- Pre-plan outfits for upcoming events
- Get reminders to prepare
- See outfit history per event type
- Travel packing assistant

**UI - Calendar View:**
```
┌──────────────────────────────────┐
│ January 2024          [+] Add    │
├──────────────────────────────────┤
│ Mon 15                           │
│ 9:00 AM - Team Meeting           │
│ Outfit: Gray blazer + jeans      │
│ [Change] [Details]               │
├──────────────────────────────────┤
│ Tue 16                           │
│ 7:00 PM - Dinner date            │
│ Outfit: Not selected             │
│ [Plan outfit] [Get suggestions]  │
└──────────────────────────────────┘
```

### 7.3 Travel Packing Lists

**Input:**
```typescript
interface TripInfo {
  destination: string
  startDate: Date
  endDate: Date
  purpose: 'business' | 'vacation' | 'both'
  activities: string[] // 'beach', 'hiking', 'dinner', etc.
  accommodation: 'hotel' | 'airbnb' | 'camping'
}
```

**Output:**
- Weather forecast for dates
- Suggested number of outfits
- Mix-and-match pieces to pack
- Checklist of accessories
- Weight/space optimization

**Algorithm:**
```typescript
function generatePackingList(trip: TripInfo): PackingList {
  const days = getDayCount(trip)
  const weather = getWeatherForecast(trip.destination, trip.dates)

  // Base formula: pack for half the days (can rewear)
  const outfitCount = Math.ceil(days / 2)

  // Select versatile pieces that mix/match
  const items = selectVersatileItems(
    userWardrobe,
    weather,
    trip.activities,
    trip.purpose
  )

  return createPackingList(items, outfitCount)
}
```

---

## 8. Social Sharing & Feedback

### 8.1 Social Feed

**Post Types:**
- Daily outfit photo
- AI recommendation showcase
- Outfit creation (canvas)
- Shopping haul
- Style milestone (badge earned)

**Feed Algorithm:**
```typescript
function generateFeed(userId: string): Post[] {
  // Priority:
  // 1. Close friends' recent posts
  // 2. Users with similar style
  // 3. Trending outfits (high engagement)
  // 4. Suggested users to follow

  return [
    ...getFriendsPosts(userId, limit: 10),
    ...getSimilarStylePosts(userId, limit: 5),
    ...getTrendingPosts(limit: 3),
  ]
}
```

### 8.2 Feedback System

**Interaction Types:**
```typescript
interface SocialFeedback {
  type: 'like' | 'love' | 'fire' | 'comment' | 'save'
  comment?: string
  suggestion?: {
    text: string
    suggestedItems?: string[] // from friend's wardrobe
  }
}
```

**Example UI:**
```
┌─────────────────────────────────┐
│ @jessica_style                  │
│ 2 hours ago                     │
│                                 │
│ [Outfit Image]                  │
│                                 │
│ "OOTD for client meeting 💼"   │
│                                 │
│ ❤️ 24  💬 5  🔥 12  📌 3       │
│                                 │
│ Comments:                       │
│ @sarah: Love this! 🔥          │
│ @mike: Try a brown belt instead?│
│ @anna: Saved for inspo! 📌     │
└─────────────────────────────────┘
```

### 8.3 Style Reels / Shorts

**Format:**
- Vertical video (9:16 ratio)
- 15-60 seconds
- Transitions between outfits
- Background music
- Text overlays

**Auto-Generation:**
```typescript
function createStyleReel(outfits: Outfit[]): VideoReel {
  // Use AI to generate video:
  // 1. Select best 3-5 outfits (high engagement)
  // 2. Add smooth transitions
  // 3. Overlay user's style stats
  // 4. Add trending audio
  // 5. Generate captions

  return {
    videoUrl: string,
    duration: number,
    thumbnailUrl: string,
    captions: string[],
  }
}
```

**Sharing Options:**
- TikTok
- Instagram Reels
- YouTube Shorts
- Direct link
- Private to friends only

### 8.4 Friend Network

**Features:**
- Send/accept friend requests
- Private friend groups
- Share wardrobe with friends
- Borrow tracking (who has what)
- Gift recommendations based on friend's style

**Privacy Levels:**
```typescript
enum PrivacyLevel {
  PUBLIC = 'public',        // Anyone can see
  FRIENDS = 'friends',      // Only approved friends
  CLOSE_FRIENDS = 'close',  // Subset of friends
  PRIVATE = 'private',      // Only me
}
```

---

## 9. Additional Features

### 9.1 Closet Analytics Dashboard

**Metrics to Display:**
- Total items count (by category)
- Total closet value
- Average item price
- Color distribution (pie chart)
- Category breakdown (bar chart)
- Seasonal coverage (radar chart)
- Occasion readiness score
- Brand diversity

**Insights Panel:**
```
💡 Insights
- You wear blue 3x more than other colors
- 40% of your closet is for work
- Consider adding more summer dresses
- Your cost-per-wear is excellent!
```

### 9.2 Multi-Item Virtual Try-On

**Challenges:**
- Current APIs only support single garment
- Need to layer multiple items

**Approach:**
```typescript
async function tryOnOutfit(userPhoto: string, outfit: Outfit) {
  // Sequential try-on (layered approach)
  let result = userPhoto

  // Order: bottoms → tops → outerwear
  for (const item of outfit.items.sort(byLayer)) {
    result = await virtualTryOn(result, item.imageUrl)
  }

  return result
}
```

**Limitations:**
- May not look perfectly realistic
- Expensive (multiple API calls)
- Slow (sequential processing)

**Future:**
- Wait for multi-garment APIs
- Train custom model
- Partner with advanced try-on providers

### 9.3 Outfit of the Day (OOTD) Calendar

**Features:**
- Track what you wore each day
- Photo log (selfie upload)
- Notes (how you felt, compliments received)
- Location tags
- Weather auto-log
- Timeline view

**UI - Calendar Grid:**
```
┌─────────────────────────────────────┐
│       January 2024                  │
├───┬───┬───┬───┬───┬───┬───┐
│ M │ T │ W │ T │ F │ S │ S │
├───┼───┼───┼───┼───┼───┼───┤
│ 1 │ 2 │ 3 │ 4 │ 5 │ 6 │ 7 │
│[•]│[•]│[ ]│[•]│[•]│[•]│[ ]│
├───┼───┼───┼───┼───┼───┼───┤
│ 8 │ 9 │10 │11 │12 │...│   │
│[•]│[•]│[•]│[ ]│[•]│   │   │
└───┴───┴───┴───┴───┴───┴───┘

• = outfit logged
Click to view details
```

### 9.4 Closet Challenges

**Challenge Ideas:**
- "10x10 Challenge" (10 items, 10 outfits)
- "No-buy month"
- "Wear everything once"
- "One color week"
- "Capsule wardrobe"

**Implementation:**
```typescript
interface Challenge {
  id: string
  name: string
  description: string
  duration: number // days
  rules: {
    itemLimit?: number
    colorRestriction?: string[]
    noPurchases?: boolean
  }
  participants: string[] // user IDs
  leaderboard: {
    userId: string
    outfitsCreated: number
    daysCompleted: number
  }[]
}
```

---

## 10. Technical Implementation Notes

### Performance Optimization

**Image Loading:**
- Lazy loading with IntersectionObserver
- Responsive images (srcset)
- WebP format with fallback
- CDN caching (Supabase Storage CDN)
- Thumbnail generation (on upload)

**Database Queries:**
- Index all foreign keys
- Use pagination (limit/offset)
- Implement cursor-based pagination for feeds
- Cache frequent queries (React Query)
- Denormalize for read-heavy operations

**AI API Optimization:**
- Rate limiting per user
- Queue system for batch processing
- Cache results for duplicate requests
- Streaming responses for long operations
- Fallback mechanisms

### Security

**Data Protection:**
- RLS on all tables
- Signed URLs for private images
- API key encryption
- Input validation and sanitization
- CSRF protection
- Rate limiting

**Privacy:**
- GDPR compliance (data export, deletion)
- Privacy policy and ToS
- Cookie consent
- Email opt-in/opt-out
- Data anonymization for analytics

---

## Summary

This document provides detailed specifications for all features of the AI Closet application. Each feature includes:
- User experience flows
- Data models
- API structures
- Algorithm descriptions
- UI mockups
- Implementation notes

Use this as a reference during development to ensure all requirements are met.

**Next:** See IMPLEMENTATION_GUIDE.md for step-by-step setup instructions.
