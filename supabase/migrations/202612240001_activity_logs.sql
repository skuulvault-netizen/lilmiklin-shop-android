-- LilMiklin Shop: activity audit trail and daily operations support
CREATE TABLE IF NOT EXISTS public.activity_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  table_name text NOT NULL,
  operation text NOT NULL CHECK (operation IN ('INSERT','UPDATE','DELETE')),
  record_id text,
  changed_by uuid,
  old_data jsonb,
  new_data jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS activity_logs_created_at_idx ON public.activity_logs(created_at DESC);
CREATE INDEX IF NOT EXISTS activity_logs_table_name_idx ON public.activity_logs(table_name);

ALTER TABLE public.activity_logs ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Owner can read activity logs" ON public.activity_logs;
CREATE POLICY "Owner can read activity logs"
ON public.activity_logs FOR SELECT TO authenticated
USING (public.is_owner());
GRANT SELECT ON public.activity_logs TO authenticated;

CREATE OR REPLACE FUNCTION public.capture_shop_activity()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  old_row jsonb;
  new_row jsonb;
  row_id text;
BEGIN
  IF TG_OP = 'INSERT' THEN
    new_row := to_jsonb(NEW);
    row_id := new_row ->> 'id';
  ELSIF TG_OP = 'UPDATE' THEN
    old_row := to_jsonb(OLD);
    new_row := to_jsonb(NEW);
    row_id := COALESCE(new_row ->> 'id', old_row ->> 'id');
  ELSE
    old_row := to_jsonb(OLD);
    row_id := old_row ->> 'id';
  END IF;

  INSERT INTO public.activity_logs(table_name, operation, record_id, changed_by, old_data, new_data)
  VALUES (TG_TABLE_NAME, TG_OP, row_id, auth.uid(), old_row, new_row);

  IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS audit_products_activity ON public.products;
CREATE TRIGGER audit_products_activity AFTER INSERT OR UPDATE OR DELETE ON public.products
FOR EACH ROW EXECUTE FUNCTION public.capture_shop_activity();

DROP TRIGGER IF EXISTS audit_orders_activity ON public.orders;
CREATE TRIGGER audit_orders_activity AFTER INSERT OR UPDATE OR DELETE ON public.orders
FOR EACH ROW EXECUTE FUNCTION public.capture_shop_activity();

DROP TRIGGER IF EXISTS audit_sales_activity ON public.sales;
CREATE TRIGGER audit_sales_activity AFTER INSERT OR UPDATE OR DELETE ON public.sales
FOR EACH ROW EXECUTE FUNCTION public.capture_shop_activity();

DROP TRIGGER IF EXISTS audit_shop_expenses_activity ON public.shop_expenses;
CREATE TRIGGER audit_shop_expenses_activity AFTER INSERT OR UPDATE OR DELETE ON public.shop_expenses
FOR EACH ROW EXECUTE FUNCTION public.capture_shop_activity();

DROP TRIGGER IF EXISTS audit_cash_sessions_activity ON public.cash_sessions;
CREATE TRIGGER audit_cash_sessions_activity AFTER INSERT OR UPDATE OR DELETE ON public.cash_sessions
FOR EACH ROW EXECUTE FUNCTION public.capture_shop_activity();

DROP TRIGGER IF EXISTS audit_cash_movements_activity ON public.cash_movements;
CREATE TRIGGER audit_cash_movements_activity AFTER INSERT OR UPDATE OR DELETE ON public.cash_movements
FOR EACH ROW EXECUTE FUNCTION public.capture_shop_activity();

DROP TRIGGER IF EXISTS audit_staff_activity ON public.staff;
CREATE TRIGGER audit_staff_activity AFTER INSERT OR UPDATE OR DELETE ON public.staff
FOR EACH ROW EXECUTE FUNCTION public.capture_shop_activity();

DROP TRIGGER IF EXISTS audit_customer_loyalty_activity ON public.customer_loyalty;
CREATE TRIGGER audit_customer_loyalty_activity AFTER INSERT OR UPDATE OR DELETE ON public.customer_loyalty
FOR EACH ROW EXECUTE FUNCTION public.capture_shop_activity();

DROP TRIGGER IF EXISTS audit_loyalty_transactions_activity ON public.loyalty_transactions;
CREATE TRIGGER audit_loyalty_transactions_activity AFTER INSERT OR UPDATE OR DELETE ON public.loyalty_transactions
FOR EACH ROW EXECUTE FUNCTION public.capture_shop_activity();

DROP TRIGGER IF EXISTS audit_shop_settings_activity ON public.shop_settings;
CREATE TRIGGER audit_shop_settings_activity AFTER INSERT OR UPDATE OR DELETE ON public.shop_settings
FOR EACH ROW EXECUTE FUNCTION public.capture_shop_activity();
