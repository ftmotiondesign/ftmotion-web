CREATE OR REPLACE FUNCTION public.crm_assign_package(p_customer uuid,p_package uuid) RETURNS uuid LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE p public.crm_packages%ROWTYPE; oid uuid; item jsonb;
BEGIN
IF NOT EXISTS(SELECT 1 FROM public.crm_customers WHERE id=p_customer AND owner=auth.uid()) THEN RAISE EXCEPTION 'Yetkisiz müşteri'; END IF;
SELECT * INTO STRICT p FROM public.crm_packages WHERE id=p_package AND owner=auth.uid() AND active;
INSERT INTO public.crm_orders(customer_id,package_id,name,amount) VALUES(p_customer,p.id,p.name,p.price) RETURNING id INTO oid;
FOR item IN SELECT value FROM jsonb_array_elements(p.items) LOOP
INSERT INTO public.crm_jobs(customer_id,order_id,name,category,quantity) VALUES(p_customer,oid,item->>'name',coalesce(item->>'category','Diğer'),(item->>'quantity')::integer);
END LOOP;
RETURN oid;
END; $$;
REVOKE ALL ON FUNCTION public.crm_assign_package(uuid,uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.crm_assign_package(uuid,uuid) TO authenticated;