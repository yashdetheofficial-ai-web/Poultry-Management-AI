
-- PRODUCTION HARDENING: UNIQUE CONSTRAINTS & INDEXES
ALTER TABLE public.payments
ADD CONSTRAINT unique_payment_id UNIQUE(payment_id);

ALTER TABLE public.payments
ADD CONSTRAINT unique_order_id UNIQUE(order_id);

CREATE INDEX idx_payments_payment_id ON public.payments(payment_id);
CREATE INDEX idx_payments_order_id ON public.payments(order_id);
CREATE INDEX idx_subscriptions_user_id ON public.subscriptions(user_id);
CREATE INDEX idx_billing_history_user_id ON public.billing_history(user_id);
