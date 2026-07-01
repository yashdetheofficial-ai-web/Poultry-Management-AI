-- Supabase PostgreSQL Schema for AI-Powered Poultry Business Planner

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 1. Profiles
CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email TEXT UNIQUE NOT NULL,
    full_name TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. Farm Types
CREATE TABLE IF NOT EXISTS public.farm_types (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name TEXT UNIQUE NOT NULL,
    description TEXT,
    cycle_duration_days INTEGER NOT NULL,
    avg_mortality_rate DECIMAL(5,2) NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 3. Construction Templates
CREATE TABLE IF NOT EXISTS public.construction_templates (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    farm_type_id UUID REFERENCES public.farm_types(id) ON DELETE CASCADE,
    sqft_per_bird DECIMAL(8,2) NOT NULL,
    open_area_percentage DECIMAL(5,2) NOT NULL,
    water_storage_per_bird_liters DECIMAL(8,2) NOT NULL,
    feed_storage_sqft_per_1000_birds DECIMAL(8,2) NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 4. Catalogs
CREATE TABLE IF NOT EXISTS public.material_catalog (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name TEXT NOT NULL,
    unit TEXT NOT NULL,
    base_price DECIMAL(10,2) NOT NULL,
    category TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.equipment_catalog (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name TEXT NOT NULL,
    farm_type_id UUID REFERENCES public.farm_types(id) ON DELETE CASCADE,
    capacity_per_unit INTEGER NOT NULL,
    base_price DECIMAL(10,2) NOT NULL,
    category TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 5. Rate Tables (Separated as requested)
CREATE TABLE IF NOT EXISTS public.bird_rates (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    state TEXT NOT NULL,
    district TEXT NOT NULL,
    rate DECIMAL(10,2) NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(state, district)
);

CREATE TABLE IF NOT EXISTS public.feed_rates (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    state TEXT NOT NULL,
    district TEXT NOT NULL,
    rate DECIMAL(10,2) NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(state, district)
);

CREATE TABLE IF NOT EXISTS public.egg_rates (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    state TEXT NOT NULL,
    district TEXT NOT NULL,
    rate DECIMAL(10,2) NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(state, district)
);

CREATE TABLE IF NOT EXISTS public.medicine_rates (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    state TEXT NOT NULL,
    district TEXT NOT NULL,
    rate_per_bird DECIMAL(10,2) NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(state, district)
);

CREATE TABLE IF NOT EXISTS public.construction_rates (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    state TEXT NOT NULL,
    district TEXT NOT NULL,
    rate_per_sqft DECIMAL(10,2) NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(state, district)
);

CREATE TABLE IF NOT EXISTS public.labor_rates (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    state TEXT NOT NULL,
    district TEXT NOT NULL,
    rate_per_day DECIMAL(10,2) NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(state, district)
);

CREATE TABLE IF NOT EXISTS public.market_rates (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    state TEXT NOT NULL,
    district TEXT NOT NULL,
    general_inflation DECIMAL(5,2),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(state, district)
);

-- 6. Business Plans & History
CREATE TABLE IF NOT EXISTS public.business_plans (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
    plan_name TEXT NOT NULL,
    farm_type TEXT NOT NULL,
    bird_count INTEGER NOT NULL,
    state TEXT NOT NULL,
    district TEXT NOT NULL,
    land_area DECIMAL(10,2),
    budget DECIMAL(15,2),
    target_market TEXT,
    total_investment DECIMAL(15,2),
    expected_revenue DECIMAL(15,2),
    expected_profit DECIMAL(15,2),
    roi_percentage DECIMAL(8,2),
    break_even_months DECIMAL(8,2),
    full_plan_json JSONB NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.plan_history (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    plan_id UUID REFERENCES public.business_plans(id) ON DELETE CASCADE,
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
    action TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.saved_plans (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    plan_id UUID REFERENCES public.business_plans(id) ON DELETE CASCADE,
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
    version_name TEXT NOT NULL,
    plan_data JSONB NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 7. Generated Reports & Chat
CREATE TABLE IF NOT EXISTS public.pdf_reports (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    plan_id UUID REFERENCES public.business_plans(id) ON DELETE CASCADE,
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
    file_type TEXT NOT NULL,
    storage_url TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.chat_history (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
    plan_id UUID REFERENCES public.business_plans(id) ON DELETE SET NULL,
    message TEXT NOT NULL,
    role TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- =========================================================================
-- SEED DATA 
-- =========================================================================

-- Farm Types & Templates
INSERT INTO public.farm_types (id, name, description, cycle_duration_days, avg_mortality_rate) VALUES 
('11111111-1111-1111-1111-111111111111', 'Broiler', 'Meat production', 45, 5.0) ON CONFLICT (name) DO NOTHING;

INSERT INTO public.construction_templates (farm_type_id, sqft_per_bird, open_area_percentage, water_storage_per_bird_liters, feed_storage_sqft_per_1000_birds) VALUES
('11111111-1111-1111-1111-111111111111', 1.2, 20.0, 0.5, 50.0);

-- Rates Seed (Maharashtra, Pune)
INSERT INTO public.bird_rates (state, district, rate) VALUES ('Maharashtra', 'Pune', 35.00) ON CONFLICT (state, district) DO UPDATE SET rate = EXCLUDED.rate;
INSERT INTO public.feed_rates (state, district, rate) VALUES ('Maharashtra', 'Pune', 38.00) ON CONFLICT (state, district) DO UPDATE SET rate = EXCLUDED.rate;
INSERT INTO public.egg_rates (state, district, rate) VALUES ('Maharashtra', 'Pune', 5.50) ON CONFLICT (state, district) DO UPDATE SET rate = EXCLUDED.rate;
INSERT INTO public.medicine_rates (state, district, rate_per_bird) VALUES ('Maharashtra', 'Pune', 3.00) ON CONFLICT (state, district) DO UPDATE SET rate_per_bird = EXCLUDED.rate_per_bird;
INSERT INTO public.construction_rates (state, district, rate_per_sqft) VALUES ('Maharashtra', 'Pune', 250.00) ON CONFLICT (state, district) DO UPDATE SET rate_per_sqft = EXCLUDED.rate_per_sqft;
INSERT INTO public.labor_rates (state, district, rate_per_day) VALUES ('Maharashtra', 'Pune', 500.00) ON CONFLICT (state, district) DO UPDATE SET rate_per_day = EXCLUDED.rate_per_day;

-- =========================================================================
-- 8. Subscriptions & Payments
-- =========================================================================

CREATE TABLE IF NOT EXISTS public.subscriptions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
    plan_name TEXT NOT NULL,
    amount DECIMAL(10,2) NOT NULL,
    status TEXT NOT NULL CHECK (status IN ('active', 'inactive', 'cancelled', 'expired')),
    payment_id TEXT,
    purchase_date TIMESTAMPTZ DEFAULT NOW(),
    expiry_date TIMESTAMPTZ, -- NULL for lifetime access
    is_lifetime BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.payments (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
    order_id TEXT NOT NULL,
    payment_id TEXT,
    signature TEXT,
    amount DECIMAL(10,2) NOT NULL,
    status TEXT NOT NULL CHECK (status IN ('created', 'success', 'failed')),
    gateway TEXT DEFAULT 'razorpay',
    invoice_url TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.billing_history (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
    subscription_id UUID REFERENCES public.subscriptions(id) ON DELETE SET NULL,
    payment_id TEXT,
    amount DECIMAL(10,2) NOT NULL,
    invoice_url TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- RLS Policies for Subscriptions, Payments & Billing History
ALTER TABLE public.subscriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.billing_history ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view their own subscriptions"
    ON public.subscriptions FOR SELECT
    USING (auth.uid() = user_id);

CREATE POLICY "Users can view their own payments"
    ON public.payments FOR SELECT
    USING (auth.uid() = user_id);

CREATE POLICY "Users can view their own billing history"
    ON public.billing_history FOR SELECT
    USING (auth.uid() = user_id);

-- IMPORTANT: INSERT and UPDATE for subscriptions, payments, and billing_history 
-- are strictly handled via the backend's Service Role Key to prevent client-side spoofing.



 
 - -   P R O D U C T I O N   H A R D E N I N G :   U N I Q U E   C O N S T R A I N T S   &   I N D E X E S  
 A L T E R   T A B L E   p u b l i c . p a y m e n t s  
 A D D   C O N S T R A I N T   u n i q u e _ p a y m e n t _ i d   U N I Q U E ( p a y m e n t _ i d ) ;  
  
 A L T E R   T A B L E   p u b l i c . p a y m e n t s  
 A D D   C O N S T R A I N T   u n i q u e _ o r d e r _ i d   U N I Q U E ( o r d e r _ i d ) ;  
  
 C R E A T E   I N D E X   i d x _ p a y m e n t s _ p a y m e n t _ i d   O N   p u b l i c . p a y m e n t s ( p a y m e n t _ i d ) ;  
 C R E A T E   I N D E X   i d x _ p a y m e n t s _ o r d e r _ i d   O N   p u b l i c . p a y m e n t s ( o r d e r _ i d ) ;  
 C R E A T E   I N D E X   i d x _ s u b s c r i p t i o n s _ u s e r _ i d   O N   p u b l i c . s u b s c r i p t i o n s ( u s e r _ i d ) ;  
 C R E A T E   I N D E X   i d x _ b i l l i n g _ h i s t o r y _ u s e r _ i d   O N   p u b l i c . b i l l i n g _ h i s t o r y ( u s e r _ i d ) ;  
 