-- =====================================================
-- Supabase Database Setup Script
-- Run this entire script in Supabase SQL Editor
-- =====================================================

-- 1. USERS TABLE (Extended Firebase Auth)
CREATE TABLE IF NOT EXISTS users (
  id TEXT PRIMARY KEY, -- Firebase UID
  name TEXT NOT NULL,
  email TEXT NOT NULL UNIQUE,
  phone TEXT,
  avatar_url TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 2. ARTICLES TABLE
CREATE TABLE IF NOT EXISTS articles (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  title TEXT NOT NULL,
  content TEXT NOT NULL,
  category TEXT NOT NULL,
  image_url TEXT,
  author_id TEXT REFERENCES users(id),
  -- Article review / publish status:
  -- 'review'    = submitted and waiting for manual review in dashboard/admin
  -- 'published' = visible in app (home feed, search, etc.)
  -- 'rejected'  = not shown in app, only for admin/reference
  status TEXT NOT NULL DEFAULT 'review',
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 3. FORUM POSTS
CREATE TABLE IF NOT EXISTS posts (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id TEXT REFERENCES users(id),
  content TEXT NOT NULL,
  likes INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 4. COMMENTS ON POSTS
CREATE TABLE IF NOT EXISTS comments (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  post_id UUID REFERENCES posts(id) ON DELETE CASCADE,
  user_id TEXT REFERENCES users(id),
  content TEXT NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 5. POST LIKES TRACKING
CREATE TABLE IF NOT EXISTS post_likes (
  user_id TEXT REFERENCES users(id),
  post_id UUID REFERENCES posts(id) ON DELETE CASCADE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  PRIMARY KEY (user_id, post_id)
);

-- 6. VETS
CREATE TABLE IF NOT EXISTS vets (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  clinic_name TEXT NOT NULL,
  phone TEXT,
  address TEXT,
  latitude DECIMAL(10, 8),
  longitude DECIMAL(11, 8),
  rating DECIMAL(2, 1) DEFAULT 4.5,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 7. DISEASES
CREATE TABLE IF NOT EXISTS diseases (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  category TEXT NOT NULL, -- Dogs, Cats, Birds, Reptiles
  severity TEXT NOT NULL, -- High, Medium, Low
  description TEXT NOT NULL,
  symptoms TEXT,
  treatment TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 8. PET ADOPTIONS
CREATE TABLE IF NOT EXISTS adoptions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id TEXT REFERENCES users(id),
  pet_name TEXT NOT NULL,
  breed TEXT NOT NULL,
  age TEXT NOT NULL,
  description TEXT,
  image_url TEXT,
  location TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 9. CHAT MESSAGES
CREATE TABLE IF NOT EXISTS messages (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  sender_id TEXT REFERENCES users(id),
  receiver_id TEXT REFERENCES users(id),
  content TEXT NOT NULL,
  read BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 10. NOTIFICATIONS
CREATE TABLE IF NOT EXISTS notifications (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id TEXT REFERENCES users(id),
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  read BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- =====================================================
-- ENABLE ROW LEVEL SECURITY (RLS)
-- =====================================================

ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE articles ENABLE ROW LEVEL SECURITY;
ALTER TABLE posts ENABLE ROW LEVEL SECURITY;
ALTER TABLE comments ENABLE ROW LEVEL SECURITY;
ALTER TABLE post_likes ENABLE ROW LEVEL SECURITY;
ALTER TABLE adoptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;
-- Vets and Diseases are public read-only, no auth needed
ALTER TABLE vets ENABLE ROW LEVEL SECURITY;
ALTER TABLE diseases ENABLE ROW LEVEL SECURITY;

-- =====================================================
-- RLS POLICIES
-- =====================================================

-- USERS POLICIES
CREATE POLICY "Users readable by all" ON users 
  FOR SELECT USING (true);
  
CREATE POLICY "Users can insert own profile" ON users 
  FOR INSERT WITH CHECK (auth.uid()::text = id);
  
CREATE POLICY "Users can update own profile" ON users 
  FOR UPDATE USING (auth.uid()::text = id);

-- ARTICLES POLICIES (Everyone can read)
CREATE POLICY "Articles readable by all" ON articles 
  FOR SELECT USING (true);

-- Allow authenticated users to submit their own articles (always saved as review)
CREATE POLICY "Users can submit articles for review" ON articles
  FOR INSERT
  WITH CHECK (
    auth.uid()::text = author_id
    AND status = 'review'
  );

-- Allow authors to update their own articles content while they are in review
CREATE POLICY "Authors can edit own review articles" ON articles
  FOR UPDATE
  USING (auth.uid()::text = author_id AND status = 'review');

-- POSTS POLICIES
CREATE POLICY "Posts readable by all" ON posts 
  FOR SELECT USING (true);
  
CREATE POLICY "Users can create posts" ON posts 
  FOR INSERT WITH CHECK (auth.uid()::text = user_id);
  
CREATE POLICY "Users can update own posts" ON posts 
  FOR UPDATE USING (auth.uid()::text = user_id);

-- COMMENTS POLICIES
CREATE POLICY "Comments readable by all" ON comments 
  FOR SELECT USING (true);
  
CREATE POLICY "Users can create comments" ON comments 
  FOR INSERT WITH CHECK (auth.uid()::text = user_id);

-- POST LIKES POLICIES
CREATE POLICY "Likes readable by all" ON post_likes 
  FOR SELECT USING (true);
  
CREATE POLICY "Users can like posts" ON post_likes 
  FOR INSERT WITH CHECK (auth.uid()::text = user_id);
  
CREATE POLICY "Users can unlike posts" ON post_likes 
  FOR DELETE USING (auth.uid()::text = user_id);

-- ADOPTIONS POLICIES
CREATE POLICY "Adoptions readable by all" ON adoptions 
  FOR SELECT USING (true);
  
CREATE POLICY "Users can create adoptions" ON adoptions 
  FOR INSERT WITH CHECK (auth.uid()::text = user_id);
  
CREATE POLICY "Users can update own adoptions" ON adoptions 
  FOR UPDATE USING (auth.uid()::text = user_id);
  
CREATE POLICY "Users can delete own adoptions" ON adoptions 
  FOR DELETE USING (auth.uid()::text = user_id);

-- MESSAGES POLICIES (Private)
CREATE POLICY "Users can read own messages" ON messages 
  FOR SELECT USING (
    auth.uid()::text = sender_id OR 
    auth.uid()::text = receiver_id
  );
  
CREATE POLICY "Users can send messages" ON messages 
  FOR INSERT WITH CHECK (auth.uid()::text = sender_id);

-- NOTIFICATIONS POLICIES
CREATE POLICY "Users can read own notifications" ON notifications 
  FOR SELECT USING (auth.uid()::text = user_id);
  
CREATE POLICY "Users can update own notifications" ON notifications 
  FOR UPDATE USING (auth.uid()::text = user_id);

-- VETS & DISEASES POLICIES (Public read-only)
CREATE POLICY "Vets readable by all" ON vets 
  FOR SELECT USING (true);
  
CREATE POLICY "Diseases readable by all" ON diseases 
  FOR SELECT USING (true);

-- =====================================================
-- SEED DATA (Sample data for testing)
-- =====================================================

-- Insert sample diseases
INSERT INTO diseases (name, category, severity, description, symptoms, treatment) VALUES
('Parvovirus', 'Dogs', 'High', 'A highly contagious virus affecting dogs.', 'Lethargy, vomiting, fever, bloody diarrhea', 'Immediate veterinary attention, IV fluids, antibiotics'),
('Feline Leukemia (FeLV)', 'Cats', 'High', 'A virus that infects cats, weakening the immune system.', 'Weight loss, pale gums, enlarged lymph nodes', 'Vaccination is key; supportive care'),
('Kennel Cough', 'Dogs', 'Medium', 'Infectious bronchitis in dogs.', 'Harsh, hacking cough', 'Rest, sometimes antibiotics'),
('Ear Mites', 'Cats', 'Low', 'Microscopic parasites in ears.', 'Itching, black debris in ears', 'Topical medication'),
('Psittacosis', 'Birds', 'Medium', 'Bacterial infection in birds.', 'Respiratory issues, lethargy', 'Antibiotics'),
('Metabolic Bone Disease', 'Reptiles', 'High', 'Common in reptiles due to calcium deficiency.', 'Soft bones, deformities', 'Calcium/vitamin D supplementation')
ON CONFLICT DO NOTHING;

-- Insert sample vets
INSERT INTO vets (name, clinic_name, phone, address, latitude, longitude, rating) VALUES
('Dr. Zahid Rahman', 'Pet Care Dhaka', '+880 1711-234567', 'Dhanmondi, Dhaka', 23.7461, 90.3742, 4.8),
('Dr. Nazia Islam', 'Healthy Paws Clinic', '+880 1712-345678', 'Gulshan, Dhaka', 23.7806, 90.4154, 4.7),
('Dr. Amir Hossain', 'Animal Wellness Center', '+880 1713-456789', 'Banani, Dhaka', 23.7937, 90.4065, 4.6)
ON CONFLICT DO NOTHING;

-- =====================================================
-- END OF SETUP SCRIPT
-- =====================================================
