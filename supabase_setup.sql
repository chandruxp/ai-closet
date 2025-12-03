-- =====================================================
-- AI Closet - Supabase Database Setup Script
-- =====================================================
-- Run this script in the Supabase SQL Editor
-- This will create all necessary tables, indexes, and RLS policies
-- =====================================================

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- =====================================================
-- TABLES
-- =====================================================

-- Profiles table (extends auth.users)
CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID REFERENCES auth.users ON DELETE CASCADE PRIMARY KEY,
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
  style_preferences JSONB DEFAULT '{}'::jsonb,

  -- Settings
  sustainability_goals JSONB DEFAULT '{}'::jsonb,
  calendar_connected BOOLEAN DEFAULT false,
  weather_location TEXT,

  -- Credits system
  credits INTEGER DEFAULT 50,
  total_credits_purchased INTEGER DEFAULT 0
);

-- Clothing items
CREATE TABLE IF NOT EXISTS public.clothing_items (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,

  -- Images
  original_image_url TEXT NOT NULL,
  background_removed_url TEXT,
  thumbnail_url TEXT,

  -- AI-detected attributes
  category TEXT NOT NULL,
  subcategory TEXT,
  colors TEXT[],
  fabric_type TEXT,
  pattern TEXT,

  -- User-provided metadata
  brand TEXT,
  purchase_date DATE,
  purchase_price DECIMAL(10,2),
  purchase_receipt_url TEXT,
  store_url TEXT,

  -- Organization
  tags TEXT[] DEFAULT ARRAY[]::TEXT[],
  season TEXT[] DEFAULT ARRAY[]::TEXT[],
  occasion TEXT[] DEFAULT ARRAY[]::TEXT[],

  -- Analytics
  wear_count INTEGER DEFAULT 0,
  last_worn_date DATE,
  times_recommended INTEGER DEFAULT 0,

  -- Timestamps
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Outfits
CREATE TABLE IF NOT EXISTS public.outfits (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,

  name TEXT,
  description TEXT,
  image_url TEXT NOT NULL,

  -- Outfit metadata
  tags TEXT[] DEFAULT ARRAY[]::TEXT[],
  season TEXT[] DEFAULT ARRAY[]::TEXT[],
  occasion TEXT[] DEFAULT ARRAY[]::TEXT[],

  -- Analytics
  wear_count INTEGER DEFAULT 0,
  last_worn_date DATE,
  average_rating DECIMAL(3,2),

  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Junction table for outfit items
CREATE TABLE IF NOT EXISTS public.outfit_items (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  outfit_id UUID REFERENCES public.outfits(id) ON DELETE CASCADE NOT NULL,
  clothing_item_id UUID REFERENCES public.clothing_items(id) ON DELETE CASCADE NOT NULL,

  -- Canvas positioning
  position_x DECIMAL(10,2),
  position_y DECIMAL(10,2),
  scale DECIMAL(5,2),
  rotation DECIMAL(5,2),
  z_index INTEGER,

  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),

  UNIQUE(outfit_id, clothing_item_id)
);

-- Outfit recommendations
CREATE TABLE IF NOT EXISTS public.outfit_recommendations (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  outfit_id UUID REFERENCES public.outfits(id) ON DELETE SET NULL,

  -- Context
  recommended_for_date DATE,
  weather_data JSONB,
  calendar_event JSONB,
  user_mood TEXT,

  -- AI reasoning
  ai_reasoning TEXT,
  confidence_score DECIMAL(3,2),

  -- User feedback
  user_feedback TEXT,
  user_rating INTEGER CHECK (user_rating >= 1 AND user_rating <= 5),
  user_notes TEXT,

  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Virtual try-on sessions
CREATE TABLE IF NOT EXISTS public.tryon_sessions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,

  -- Input
  user_photo_url TEXT NOT NULL,
  clothing_item_id UUID REFERENCES public.clothing_items(id) ON DELETE SET NULL,
  outfit_id UUID REFERENCES public.outfits(id) ON DELETE SET NULL,
  external_item_url TEXT,

  -- Output
  result_image_url TEXT,
  processing_status TEXT DEFAULT 'pending',
  error_message TEXT,

  -- Credits
  credits_used INTEGER DEFAULT 1,

  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  completed_at TIMESTAMP WITH TIME ZONE
);

-- Calendar events
CREATE TABLE IF NOT EXISTS public.calendar_events (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,

  event_name TEXT NOT NULL,
  event_type TEXT,
  event_date TIMESTAMP WITH TIME ZONE NOT NULL,
  event_location TEXT,

  -- Outfit planning
  planned_outfit_id UUID REFERENCES public.outfits(id) ON DELETE SET NULL,
  outfit_notes TEXT,

  -- Integration metadata
  external_calendar_id TEXT,
  external_event_id TEXT,
  calendar_provider TEXT,

  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Social sharing
CREATE TABLE IF NOT EXISTS public.social_posts (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,

  outfit_id UUID REFERENCES public.outfits(id) ON DELETE CASCADE NOT NULL,
  caption TEXT,
  image_url TEXT NOT NULL,

  -- Visibility
  visibility TEXT DEFAULT 'friends',

  -- Engagement
  likes_count INTEGER DEFAULT 0,
  comments_count INTEGER DEFAULT 0,

  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Social feedback
CREATE TABLE IF NOT EXISTS public.social_feedback (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  post_id UUID REFERENCES public.social_posts(id) ON DELETE CASCADE NOT NULL,
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,

  feedback_type TEXT,
  comment_text TEXT,
  suggested_changes JSONB,

  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Wear history
CREATE TABLE IF NOT EXISTS public.wear_history (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,

  clothing_item_id UUID REFERENCES public.clothing_items(id) ON DELETE CASCADE,
  outfit_id UUID REFERENCES public.outfits(id) ON DELETE SET NULL,

  worn_date DATE NOT NULL,
  occasion TEXT,
  notes TEXT,

  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Shopping suggestions
CREATE TABLE IF NOT EXISTS public.shopping_suggestions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,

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
  user_action TEXT,

  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Credits transactions
CREATE TABLE IF NOT EXISTS public.credit_transactions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,

  amount INTEGER NOT NULL,
  transaction_type TEXT,
  description TEXT,

  -- Payment info
  stripe_payment_id TEXT,
  amount_paid DECIMAL(10,2),

  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Friend connections
CREATE TABLE IF NOT EXISTS public.friendships (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  friend_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,

  status TEXT DEFAULT 'pending', -- pending, accepted, blocked

  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  accepted_at TIMESTAMP WITH TIME ZONE,

  UNIQUE(user_id, friend_id),
  CHECK (user_id != friend_id)
);

-- =====================================================
-- INDEXES
-- =====================================================

-- Profiles
CREATE INDEX IF NOT EXISTS idx_profiles_email ON public.profiles(email);

-- Clothing items
CREATE INDEX IF NOT EXISTS idx_clothing_user_id ON public.clothing_items(user_id);
CREATE INDEX IF NOT EXISTS idx_clothing_category ON public.clothing_items(category);
CREATE INDEX IF NOT EXISTS idx_clothing_tags ON public.clothing_items USING GIN(tags);
CREATE INDEX IF NOT EXISTS idx_clothing_created_at ON public.clothing_items(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_clothing_season ON public.clothing_items USING GIN(season);
CREATE INDEX IF NOT EXISTS idx_clothing_occasion ON public.clothing_items USING GIN(occasion);

-- Outfits
CREATE INDEX IF NOT EXISTS idx_outfits_user_id ON public.outfits(user_id);
CREATE INDEX IF NOT EXISTS idx_outfits_tags ON public.outfits USING GIN(tags);
CREATE INDEX IF NOT EXISTS idx_outfits_created_at ON public.outfits(created_at DESC);

-- Outfit items
CREATE INDEX IF NOT EXISTS idx_outfit_items_outfit ON public.outfit_items(outfit_id);
CREATE INDEX IF NOT EXISTS idx_outfit_items_clothing ON public.outfit_items(clothing_item_id);

-- Recommendations
CREATE INDEX IF NOT EXISTS idx_recommendations_user_date ON public.outfit_recommendations(user_id, recommended_for_date);
CREATE INDEX IF NOT EXISTS idx_recommendations_created ON public.outfit_recommendations(created_at DESC);

-- Try-on sessions
CREATE INDEX IF NOT EXISTS idx_tryon_user ON public.tryon_sessions(user_id);
CREATE INDEX IF NOT EXISTS idx_tryon_status ON public.tryon_sessions(processing_status);

-- Calendar
CREATE INDEX IF NOT EXISTS idx_calendar_user_date ON public.calendar_events(user_id, event_date);

-- Social posts
CREATE INDEX IF NOT EXISTS idx_social_posts_user ON public.social_posts(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_social_posts_visibility ON public.social_posts(visibility, created_at DESC);

-- Social feedback
CREATE INDEX IF NOT EXISTS idx_social_feedback_post ON public.social_feedback(post_id);
CREATE INDEX IF NOT EXISTS idx_social_feedback_user ON public.social_feedback(user_id);

-- Wear history
CREATE INDEX IF NOT EXISTS idx_wear_history_user_date ON public.wear_history(user_id, worn_date DESC);
CREATE INDEX IF NOT EXISTS idx_wear_history_item ON public.wear_history(clothing_item_id);

-- Shopping suggestions
CREATE INDEX IF NOT EXISTS idx_shopping_user ON public.shopping_suggestions(user_id, created_at DESC);

-- Credit transactions
CREATE INDEX IF NOT EXISTS idx_credit_trans_user ON public.credit_transactions(user_id, created_at DESC);

-- Friendships
CREATE INDEX IF NOT EXISTS idx_friendships_user ON public.friendships(user_id);
CREATE INDEX IF NOT EXISTS idx_friendships_friend ON public.friendships(friend_id);
CREATE INDEX IF NOT EXISTS idx_friendships_status ON public.friendships(status);

-- =====================================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- =====================================================

-- Enable RLS on all tables
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.clothing_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.outfits ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.outfit_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.outfit_recommendations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tryon_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.calendar_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.social_posts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.social_feedback ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.wear_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.shopping_suggestions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.credit_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.friendships ENABLE ROW LEVEL SECURITY;

-- Profiles policies
CREATE POLICY "Users can view own profile" ON public.profiles
  FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update own profile" ON public.profiles
  FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Users can insert own profile" ON public.profiles
  FOR INSERT WITH CHECK (auth.uid() = id);

-- Clothing items policies
CREATE POLICY "Users can view own clothing" ON public.clothing_items
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own clothing" ON public.clothing_items
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own clothing" ON public.clothing_items
  FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can delete own clothing" ON public.clothing_items
  FOR DELETE USING (auth.uid() = user_id);

-- Outfits policies
CREATE POLICY "Users can view own outfits" ON public.outfits
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own outfits" ON public.outfits
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own outfits" ON public.outfits
  FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can delete own outfits" ON public.outfits
  FOR DELETE USING (auth.uid() = user_id);

-- Outfit items policies
CREATE POLICY "Users can view own outfit items" ON public.outfit_items
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.outfits
      WHERE outfits.id = outfit_items.outfit_id
      AND outfits.user_id = auth.uid()
    )
  );

CREATE POLICY "Users can manage own outfit items" ON public.outfit_items
  FOR ALL USING (
    EXISTS (
      SELECT 1 FROM public.outfits
      WHERE outfits.id = outfit_items.outfit_id
      AND outfits.user_id = auth.uid()
    )
  );

-- Recommendations policies
CREATE POLICY "Users can view own recommendations" ON public.outfit_recommendations
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own recommendations" ON public.outfit_recommendations
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own recommendations" ON public.outfit_recommendations
  FOR UPDATE USING (auth.uid() = user_id);

-- Try-on sessions policies
CREATE POLICY "Users can view own tryon sessions" ON public.tryon_sessions
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own tryon sessions" ON public.tryon_sessions
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own tryon sessions" ON public.tryon_sessions
  FOR UPDATE USING (auth.uid() = user_id);

-- Calendar events policies
CREATE POLICY "Users can manage own calendar events" ON public.calendar_events
  FOR ALL USING (auth.uid() = user_id);

-- Social posts policies
CREATE POLICY "Users can view accessible posts" ON public.social_posts
  FOR SELECT USING (
    visibility = 'public' OR
    user_id = auth.uid() OR
    (visibility = 'friends' AND EXISTS (
      SELECT 1 FROM public.friendships
      WHERE (user_id = social_posts.user_id AND friend_id = auth.uid() AND status = 'accepted')
         OR (friend_id = social_posts.user_id AND user_id = auth.uid() AND status = 'accepted')
    ))
  );

CREATE POLICY "Users can insert own posts" ON public.social_posts
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own posts" ON public.social_posts
  FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can delete own posts" ON public.social_posts
  FOR DELETE USING (auth.uid() = user_id);

-- Social feedback policies
CREATE POLICY "Users can view feedback on accessible posts" ON public.social_feedback
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.social_posts
      WHERE social_posts.id = social_feedback.post_id
      AND (
        social_posts.visibility = 'public' OR
        social_posts.user_id = auth.uid() OR
        (social_posts.visibility = 'friends' AND EXISTS (
          SELECT 1 FROM public.friendships
          WHERE (user_id = social_posts.user_id AND friend_id = auth.uid() AND status = 'accepted')
             OR (friend_id = social_posts.user_id AND user_id = auth.uid() AND status = 'accepted')
        ))
      )
    )
  );

CREATE POLICY "Users can insert feedback" ON public.social_feedback
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete own feedback" ON public.social_feedback
  FOR DELETE USING (auth.uid() = user_id);

-- Wear history policies
CREATE POLICY "Users can manage own wear history" ON public.wear_history
  FOR ALL USING (auth.uid() = user_id);

-- Shopping suggestions policies
CREATE POLICY "Users can view own suggestions" ON public.shopping_suggestions
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can update own suggestions" ON public.shopping_suggestions
  FOR UPDATE USING (auth.uid() = user_id);

-- Credit transactions policies
CREATE POLICY "Users can view own transactions" ON public.credit_transactions
  FOR SELECT USING (auth.uid() = user_id);

-- Friendships policies
CREATE POLICY "Users can view own friendships" ON public.friendships
  FOR SELECT USING (auth.uid() = user_id OR auth.uid() = friend_id);

CREATE POLICY "Users can create friendships" ON public.friendships
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own friendships" ON public.friendships
  FOR UPDATE USING (auth.uid() = user_id OR auth.uid() = friend_id);

CREATE POLICY "Users can delete own friendships" ON public.friendships
  FOR DELETE USING (auth.uid() = user_id OR auth.uid() = friend_id);

-- =====================================================
-- FUNCTIONS & TRIGGERS
-- =====================================================

-- Function to automatically update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply updated_at trigger to relevant tables
CREATE TRIGGER update_profiles_updated_at BEFORE UPDATE ON public.profiles
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_clothing_items_updated_at BEFORE UPDATE ON public.clothing_items
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_outfits_updated_at BEFORE UPDATE ON public.outfits
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_calendar_events_updated_at BEFORE UPDATE ON public.calendar_events
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Function to create profile on user signup
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, email, full_name, avatar_url)
  VALUES (
    NEW.id,
    NEW.email,
    NEW.raw_user_meta_data->>'full_name',
    NEW.raw_user_meta_data->>'avatar_url'
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger to create profile on signup
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Function to update engagement counts on social posts
CREATE OR REPLACE FUNCTION update_post_engagement()
RETURNS TRIGGER AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF NEW.feedback_type IN ('like', 'love', 'fire') THEN
      UPDATE public.social_posts
      SET likes_count = likes_count + 1
      WHERE id = NEW.post_id;
    ELSIF NEW.feedback_type = 'comment' THEN
      UPDATE public.social_posts
      SET comments_count = comments_count + 1
      WHERE id = NEW.post_id;
    END IF;
  ELSIF TG_OP = 'DELETE' THEN
    IF OLD.feedback_type IN ('like', 'love', 'fire') THEN
      UPDATE public.social_posts
      SET likes_count = GREATEST(0, likes_count - 1)
      WHERE id = OLD.post_id;
    ELSIF OLD.feedback_type = 'comment' THEN
      UPDATE public.social_posts
      SET comments_count = GREATEST(0, comments_count - 1)
      WHERE id = OLD.post_id;
    END IF;
  END IF;
  RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_social_post_counts
  AFTER INSERT OR DELETE ON public.social_feedback
  FOR EACH ROW EXECUTE FUNCTION update_post_engagement();

-- =====================================================
-- STORAGE BUCKETS & POLICIES
-- =====================================================

-- Note: Run these separately in the Supabase Dashboard > Storage
-- or use the Supabase CLI

-- Create buckets
INSERT INTO storage.buckets (id, name, public)
VALUES
  ('clothing-images', 'clothing-images', false),
  ('outfit-images', 'outfit-images', false),
  ('user-photos', 'user-photos', false),
  ('tryon-results', 'tryon-results', false)
ON CONFLICT (id) DO NOTHING;

-- Storage policies for clothing-images bucket
CREATE POLICY "Users can upload own clothing images"
ON storage.objects FOR INSERT
WITH CHECK (
  bucket_id = 'clothing-images' AND
  (storage.foldername(name))[1] = auth.uid()::text
);

CREATE POLICY "Users can view own clothing images"
ON storage.objects FOR SELECT
USING (
  bucket_id = 'clothing-images' AND
  (storage.foldername(name))[1] = auth.uid()::text
);

CREATE POLICY "Users can update own clothing images"
ON storage.objects FOR UPDATE
USING (
  bucket_id = 'clothing-images' AND
  (storage.foldername(name))[1] = auth.uid()::text
);

CREATE POLICY "Users can delete own clothing images"
ON storage.objects FOR DELETE
USING (
  bucket_id = 'clothing-images' AND
  (storage.foldername(name))[1] = auth.uid()::text
);

-- Repeat similar policies for other buckets (outfit-images, user-photos, tryon-results)
-- Replace 'clothing-images' with the respective bucket name

-- =====================================================
-- COMPLETED
-- =====================================================

-- Your database is now set up!
-- Next steps:
-- 1. Verify all tables were created
-- 2. Test RLS policies
-- 3. Set up storage buckets in Supabase Dashboard
-- 4. Configure authentication providers
-- 5. Start building your API routes
