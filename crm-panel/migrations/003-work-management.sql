BEGIN;
CREATE TABLE IF NOT EXISTS public.crm_catalog (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), owner uuid NOT NULL DEFAULT auth.uid(),
 category text NOT NULL, name text NOT NULL, price numeric(14,2) NOT NULL DEFAULT 0 CHECK(price>=0), active boolean NOT NULL DEFAULT true
);
CREATE TABLE IF NOT EXISTS public.crm_packages (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), owner uuid NOT NULL DEFAULT auth.uid(),
 name text NOT NULL, price numeric(14,2) NOT NULL CHECK(price>=0), items jsonb NOT NULL DEFAULT '[]', active boolean NOT NULL DEFAULT true,
 period text NOT NULL DEFAULT 'Tek seferlik'
);
ALTER TABLE public.crm_customers ADD COLUMN IF NOT EXISTS work_mode text NOT NULL DEFAULT 'legacy';
CREATE TABLE IF NOT EXISTS public.crm_orders (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), customer_id uuid NOT NULL REFERENCES public.crm_customers(id) ON DELETE RESTRICT,
 package_id uuid REFERENCES public.crm_packages(id) ON DELETE RESTRICT, name text NOT NULL, amount numeric(14,2) NOT NULL CHECK(amount>=0), created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.crm_jobs (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), customer_id uuid NOT NULL REFERENCES public.crm_customers(id) ON DELETE RESTRICT,
 order_id uuid REFERENCES public.crm_orders(id) ON DELETE RESTRICT, category text NOT NULL DEFAULT 'Diğer', name text NOT NULL,
 quantity integer NOT NULL DEFAULT 1 CHECK(quantity>0), delivered_quantity integer NOT NULL DEFAULT 0 CHECK(delivered_quantity>=0 AND delivered_quantity<=quantity),
 amount numeric(14,2) NOT NULL DEFAULT 0 CHECK(amount>=0), status text NOT NULL DEFAULT 'Bekliyor' CHECK(status IN ('Bekliyor','Hazırlanıyor','Onay bekliyor','Teslim edildi')),
 start_date date, due_date date, delivered_date date, description text, link text, created_at timestamptz NOT NULL DEFAULT now()
);
DO $migration$
DECLARE t text;
BEGIN
 FOREACH t IN ARRAY ARRAY['crm_catalog','crm_packages','crm_orders','crm_jobs'] LOOP
 EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY',t);
 EXECUTE format('REVOKE ALL ON public.%I FROM anon, authenticated',t);
 EXECUTE format('GRANT SELECT, INSERT, UPDATE ON public.%I TO authenticated',t);
 EXECUTE format('DROP POLICY IF EXISTS crm_owner ON public.%I',t);
 IF t IN ('crm_catalog','crm_packages') THEN
 EXECUTE format('CREATE POLICY crm_owner ON public.%I FOR ALL TO authenticated USING (owner=auth.uid()) WITH CHECK (owner=auth.uid())',t);
 ELSE
 EXECUTE format('CREATE POLICY crm_owner ON public.%I FOR ALL TO authenticated USING (EXISTS (SELECT 1 FROM public.crm_customers c WHERE c.id=customer_id AND c.owner=auth.uid())) WITH CHECK (EXISTS (SELECT 1 FROM public.crm_customers c WHERE c.id=customer_id AND c.owner=auth.uid()))',t);
 END IF;
 END LOOP;
END $migration$;
CREATE INDEX IF NOT EXISTS crm_jobs_customer_idx ON public.crm_jobs(customer_id);
CREATE INDEX IF NOT EXISTS crm_orders_customer_idx ON public.crm_orders(customer_id);
COMMIT;
SELECT 'İş takip altyapısı hazır' AS sonuc;