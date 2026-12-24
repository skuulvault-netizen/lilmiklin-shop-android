-- Allow the mNotify Edge Function (service_role) to create and update SMS logs.
-- Keep app-side log history limited to the signed-in user's own records.

ALTER TABLE public.sms_logs ENABLE ROW LEVEL SECURITY;

GRANT SELECT ON TABLE public.sms_logs TO authenticated;
GRANT SELECT, INSERT, UPDATE ON TABLE public.sms_logs TO service_role;

DROP POLICY IF EXISTS "Users can view their own SMS logs" ON public.sms_logs;
CREATE POLICY "Users can view their own SMS logs"
ON public.sms_logs
FOR SELECT
TO authenticated
USING (user_id = auth.uid());
