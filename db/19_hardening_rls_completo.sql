-- ============================================================================
-- DTZ — Hardening Completo de RLS (Tablas Secundarias y Audit Log)
-- Ejecutar en: Supabase → SQL Editor → New Query
--
-- Complementa a 16_auditoria_seguridad.sql cerrando las tablas que aún
-- permitían escritura a cualquier usuario 'authenticated' sin validar rol.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.dtz_has_role(allowed_roles TEXT[])
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.profiles
    WHERE id = auth.uid()
      AND role = ANY(allowed_roles)
  );
$$;

-- ── 1. banners (lectura pública, gestión solo admin/superadmin) ────────────
DO $$ BEGIN
  IF to_regclass('public.banners') IS NOT NULL THEN
    DROP POLICY IF EXISTS "Auth manage banners" ON public.banners;
    DROP POLICY IF EXISTS "Authenticated can manage banners" ON public.banners;
    DROP POLICY IF EXISTS "Admins can manage banners" ON public.banners;

    CREATE POLICY "Admins can manage banners"
      ON public.banners FOR ALL
      TO authenticated
      USING (public.dtz_has_role(ARRAY['admin', 'superadmin']))
      WITH CHECK (public.dtz_has_role(ARRAY['admin', 'superadmin']));
  END IF;
END $$;

-- ── 2. product_overrides (lectura pública, escritura admin/superadmin) ──────
DO $$ BEGIN
  IF to_regclass('public.product_overrides') IS NOT NULL THEN
    DROP POLICY IF EXISTS "Auth write overrides" ON public.product_overrides;
    DROP POLICY IF EXISTS "Admins can manage overrides" ON public.product_overrides;

    CREATE POLICY "Admins can manage overrides"
      ON public.product_overrides FOR ALL
      TO authenticated
      USING (public.dtz_has_role(ARRAY['admin', 'superadmin']))
      WITH CHECK (public.dtz_has_role(ARRAY['admin', 'superadmin']));
  END IF;
END $$;

-- ── 3. promotions (lectura pública, gestión solo admin/superadmin) ──────────
DO $$ BEGIN
  IF to_regclass('public.promotions') IS NOT NULL THEN
    DROP POLICY IF EXISTS "Auth manage promotions" ON public.promotions;
    DROP POLICY IF EXISTS "Admins can manage promotions" ON public.promotions;

    CREATE POLICY "Admins can manage promotions"
      ON public.promotions FOR ALL
      TO authenticated
      USING (public.dtz_has_role(ARRAY['admin', 'superadmin']))
      WITH CHECK (public.dtz_has_role(ARRAY['admin', 'superadmin']));
  END IF;
END $$;

-- ── 4. contact_items (lectura pública, gestión solo admin/superadmin) ───────
DO $$ BEGIN
  IF to_regclass('public.contact_items') IS NOT NULL THEN
    DROP POLICY IF EXISTS "Auth manage contact_items" ON public.contact_items;
    DROP POLICY IF EXISTS "Admins can manage contact_items" ON public.contact_items;

    CREATE POLICY "Admins can manage contact_items"
      ON public.contact_items FOR ALL
      TO authenticated
      USING (public.dtz_has_role(ARRAY['admin', 'superadmin']))
      WITH CHECK (public.dtz_has_role(ARRAY['admin', 'superadmin']));
  END IF;
END $$;

-- ── 5. audit_log (append-only: staff/admin insertan, solo admin lee) ────────
DO $$ BEGIN
  IF to_regclass('public.audit_log') IS NOT NULL THEN
    DROP POLICY IF EXISTS "Auth manage audit_log" ON public.audit_log;
    DROP POLICY IF EXISTS "Staff can insert audit_log" ON public.audit_log;
    DROP POLICY IF EXISTS "Admins can read audit_log" ON public.audit_log;

    CREATE POLICY "Staff can insert audit_log"
      ON public.audit_log FOR INSERT
      TO authenticated
      WITH CHECK (public.dtz_has_role(ARRAY['staff', 'admin', 'superadmin']));

    CREATE POLICY "Admins can read audit_log"
      ON public.audit_log FOR SELECT
      TO authenticated
      USING (public.dtz_has_role(ARRAY['admin', 'superadmin']));
  END IF;
END $$;

NOTIFY pgrst, 'reload schema';
