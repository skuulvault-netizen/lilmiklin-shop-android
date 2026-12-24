ALTER TABLE public.sales
ADD COLUMN IF NOT EXISTS customer_phone text;

CREATE OR REPLACE FUNCTION public.record_shop_sale(
  p_sale jsonb,
  p_product_id uuid DEFAULT NULL,
  p_quantity numeric DEFAULT NULL
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_product public.products%ROWTYPE;
  v_sale_id uuid;
  v_qty numeric;
BEGIN
  IF v_uid IS NULL OR NOT (public.is_active() OR public.is_owner()) THEN
    RAISE EXCEPTION 'Only active shop staff can record sales';
  END IF;

  IF p_product_id IS NOT NULL THEN
    v_qty := COALESCE(p_quantity, 0);
    IF v_qty <= 0 THEN RAISE EXCEPTION 'Sale quantity must be greater than zero'; END IF;
    SELECT * INTO v_product
    FROM public.products
    WHERE id = p_product_id AND is_active = true
    FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Selected product is unavailable'; END IF;
    IF COALESCE(v_product.stock_quantity, 0) < v_qty THEN
      RAISE EXCEPTION 'Insufficient stock for %. Available: %, requested: %',
        v_product.name, v_product.stock_quantity, v_qty;
    END IF;
  END IF;

  INSERT INTO public.sales (
    cash_session_id, items, subtotal, discount, total, payment_method,
    amount_received, change_given, payment_status, cashier_id, notes, customer_phone
  ) VALUES (
    NULLIF(p_sale ->> 'cash_session_id', '')::uuid,
    COALESCE(p_sale -> 'items', '[]'::jsonb),
    COALESCE((p_sale ->> 'subtotal')::numeric, 0),
    COALESCE((p_sale ->> 'discount')::numeric, 0),
    COALESCE((p_sale ->> 'total')::numeric, 0),
    COALESCE(p_sale ->> 'payment_method', 'cash'),
    COALESCE((p_sale ->> 'amount_received')::numeric, 0),
    COALESCE((p_sale ->> 'change_given')::numeric, 0),
    COALESCE(p_sale ->> 'payment_status', 'paid'),
    v_uid,
    NULLIF(p_sale ->> 'notes', ''),
    NULLIF(p_sale ->> 'customer_phone', '')
  ) RETURNING id INTO v_sale_id;

  IF p_product_id IS NOT NULL THEN
    UPDATE public.products
    SET stock_quantity = stock_quantity - v_qty,
        updated_at = now()
    WHERE id = p_product_id;
  END IF;

  RETURN v_sale_id;
END;
$$;

GRANT EXECUTE ON FUNCTION public.record_shop_sale(jsonb, uuid, numeric) TO authenticated;
