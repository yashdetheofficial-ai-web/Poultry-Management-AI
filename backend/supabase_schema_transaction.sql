-- PL/pgSQL Function for Atomic Payment Processing
-- This ensures payment, subscription, and billing_history are strictly atomic.

CREATE OR REPLACE FUNCTION public.process_payment_transaction(
    p_user_id UUID,
    p_order_id TEXT,
    p_payment_id TEXT,
    p_signature TEXT,
    p_amount DECIMAL,
    p_gateway TEXT,
    p_invoice_url TEXT
) RETURNS JSONB AS $$
DECLARE
    v_sub_id UUID;
    v_result JSONB;
BEGIN
    -- 1. Insert Payment (Database constraint unique_payment_id will automatically throw if duplicate)
    INSERT INTO public.payments (user_id, order_id, payment_id, signature, amount, status, gateway, invoice_url)
    VALUES (p_user_id, p_order_id, p_payment_id, p_signature, p_amount, 'success', p_gateway, p_invoice_url);

    -- 2. Insert or Retrieve Subscription
    SELECT id INTO v_sub_id 
    FROM public.subscriptions 
    WHERE user_id = p_user_id AND status = 'active'
    LIMIT 1;

    IF v_sub_id IS NULL THEN
        INSERT INTO public.subscriptions (user_id, plan_name, amount, status, payment_id, is_lifetime)
        VALUES (p_user_id, 'Poultry AI Pro', p_amount, 'active', p_payment_id, TRUE)
        RETURNING id INTO v_sub_id;
    END IF;

    -- 3. Insert Billing History
    INSERT INTO public.billing_history (user_id, subscription_id, payment_id, amount, invoice_url)
    VALUES (p_user_id, v_sub_id, p_payment_id, p_amount, p_invoice_url);

    -- Success result
    v_result := jsonb_build_object('status', 'success', 'subscription_id', v_sub_id);
    RETURN v_result;

EXCEPTION
    WHEN unique_violation THEN
        RAISE EXCEPTION 'Database Constraint Violation: Duplicate Payment ID or Order ID.';
    WHEN OTHERS THEN
        RAISE EXCEPTION 'Transaction failed: %', SQLERRM;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
