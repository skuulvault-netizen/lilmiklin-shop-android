-- LilMiklin Shop: expenses, customer loyalty and owner-only backup snapshots

CREATE TABLE IF NOT EXISTS public.shop_expenses (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  description text NOT NULL,
  category text NOT NULL DEFAULT 'General',
  amount numeric(12,2) NOT NULL CHECK (amount > 0),
  expense_date date NOT NULL DEFAULT CURRENT_DATE,
  notes text,
  created_by uuid NOT NULL REFERENCES auth.users(id),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.customer_loyalty (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  customer_name text NOT NULL,
  customer_phone text NOT NULL UNIQUE,
  points_balance integer NOT NULL DEFAULT 0 CHECK (points_balance >= 0),
  total_spent numeric(12,2) NOT NULL DEFAULT 0 CHECK (total_spent >= 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.loyalty_transactions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  customer_id uuid NOT NULL REFERENCES public.customer_loyalty(id) ON DELETE CASCADE,
  points_change integer NOT NULL CHECK (points_change <> 0),
  transaction_type text NOT NULL CHECK (transaction_type IN ('purchase', 'redeem', 'adjustment')),
  description text,
  sale_id uuid REFERENCES public.sales(id) ON DELETE SET NULL,
  created_by uuid NOT NULL REFERENCES auth.users(id),
  created_at timestamptz NOT NULL DEFAULT now()
);

-- App-created snapshots are private to the shop owner.
CREATE TABLE IF NOT EXISTS public.shop_backups (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  label text NOT NULL DEFAULT 'Shop data backup',
  backup_data jsonb NOT NULL,
  created_by uuid NOT NULL REFERENCES auth.users(id),
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.shop_expenses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.customer_loyalty ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.loyalty_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.shop_backups ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "active staff manage shop expenses" ON public.shop_expenses;
CREATE POLICY "active staff manage shop expenses"
ON public.shop_expenses FOR ALL TO authenticated
USING (public.is_active() OR public.is_owner())
WITH CHECK (public.is_active() OR public.is_owner());

DROP POLICY IF EXISTS "active staff manage customer loyalty" ON public.customer_loyalty;
CREATE POLICY "active staff manage customer loyalty"
ON public.customer_loyalty FOR ALL TO authenticated
USING (public.is_active() OR public.is_owner())
WITH CHECK (public.is_active() OR public.is_owner());

DROP POLICY IF EXISTS "active staff manage loyalty transactions" ON public.loyalty_transactions;
CREATE POLICY "active staff manage loyalty transactions"
ON public.loyalty_transactions FOR ALL TO authenticated
USING (public.is_active() OR public.is_owner())
WITH CHECK (public.is_active() OR public.is_owner());

DROP POLICY IF EXISTS "owner manages shop backups" ON public.shop_backups;
CREATE POLICY "owner manages shop backups"
ON public.shop_backups FOR ALL TO authenticated
USING (public.is_owner())
WITH CHECK (public.is_owner());

GRANT SELECT, INSERT, UPDATE, DELETE ON public.shop_expenses TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.customer_loyalty TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.loyalty_transactions TO authenticated;
GRANT SELECT, INSERT, DELETE ON public.shop_backups TO authenticated;
