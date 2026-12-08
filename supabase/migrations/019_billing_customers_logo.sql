-- 019: bills for customers who are not on the portal, our own products on bills, logo and phone on bills
alter table public.boh_restaurants add column if not exists billing_only boolean not null default false;
alter table public.boh_settings add column if not exists invoice_logo_url text, add column if not exists company_phone text;

-- a customer we only bill (no login, no ordering list)
create or replace function public.boh_quick_customer(p_name text, p_contact text default null, p_phone text default null,
  p_email text default null, p_address text default null, p_gstin text default null)
returns uuid language plpgsql security definer set search_path = public as $$
declare v uuid;
begin
  if not boh_is_team() then raise exception 'Only our team can add customers'; end if;
  if coalesce(trim(p_name), '') = '' then raise exception 'Enter the customer name'; end if;
  if exists (select 1 from boh_restaurants where lower(trim(name)) = lower(trim(p_name))) then
    raise exception 'A customer called % already exists — choose it from the list', trim(p_name);
  end if;
  insert into boh_restaurants (name, outlet_type, contact_name, phone, email, address, gstin, active, billing_only, notes)
  values (trim(p_name), 'Billing only', nullif(trim(p_contact), ''), nullif(trim(p_phone), ''), nullif(lower(trim(p_email)), ''),
          nullif(trim(p_address), ''), nullif(upper(trim(p_gstin)), ''), true, true, 'Added from New bill (not on the portal)')
  returning id into v;
  return v;
end $$;
revoke execute on function public.boh_quick_customer(text, text, text, text, text, text) from public, anon;
grant execute on function public.boh_quick_customer(text, text, text, text, text, text) to authenticated;

-- one of our own products, added while billing; optional cost is saved under "Back of House Co (own stock)"
create or replace function public.boh_quick_product(p_category uuid, p_name text, p_unit text, p_cost numeric default null)
returns uuid language plpgsql security definer set search_path = public as $$
declare v uuid; v_vendor uuid;
begin
  if not boh_is_team() then raise exception 'Only our team can add products'; end if;
  if coalesce(trim(p_name), '') = '' or coalesce(trim(p_unit), '') = '' then raise exception 'Enter the item name and unit'; end if;
  if not exists (select 1 from boh_categories where id = p_category) then raise exception 'Choose a category'; end if;
  select id into v from boh_products where lower(trim(name)) = lower(trim(p_name)) and active limit 1;
  if v is null then
    insert into boh_products (category_id, name, unit, active) values (p_category, trim(p_name), trim(p_unit), true) returning id into v;
  end if;
  if p_cost is not null and p_cost > 0 then
    select id into v_vendor from boh_vendors where name = 'Back of House Co (own stock)';
    if v_vendor is null then
      insert into boh_vendors (name, phones, delivery_style, active, approval, notes)
      values ('Back of House Co (own stock)', '{}', 'porter', true, 'approved', 'Our own products') returning id into v_vendor;
    end if;
    insert into boh_vendor_rates (vendor_id, product_id, rate, active, updated_at) values (v_vendor, v, p_cost, true, now())
      on conflict (vendor_id, product_id) do update set rate = excluded.rate, active = true, updated_at = now();
  end if;
  return v;
end $$;
revoke execute on function public.boh_quick_product(uuid, text, text, numeric) from public, anon;
grant execute on function public.boh_quick_product(uuid, text, text, numeric) to authenticated;

-- product list (all active items; no price = type one) with this restaurant's prices, for creating a bill from the backend (admins and coordinators)
create or replace function public.boh_bill_catalog(p_rest uuid)
returns table (product_id uuid, product_name text, display_name text, category_name text, unit text, price numeric, on_list boolean)
language plpgsql stable security definer set search_path = public as $$
begin
  if not boh_is_team() then raise exception 'not allowed'; end if;
  return query
  select p.id, p.name, nullif(trim(rp.display_name), ''), c.name, p.unit, boh_selling_price(p_rest, p.id), coalesce(rp.active, false)
    from boh_products p
    join boh_categories c on c.id = p.category_id
    left join boh_restaurant_products rp on rp.restaurant_id = p_rest and rp.product_id = p.id
   where p.active
   order by coalesce(rp.active, false) desc, c.name, p.name;
end $$;
revoke execute on function public.boh_bill_catalog(uuid) from public, anon;
grant execute on function public.boh_bill_catalog(uuid) to authenticated;


create or replace function public.boh_invoice(p_order uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare o boh_orders; res jsonb;
begin
  select * into o from boh_orders where id = p_order;
  if not found then raise exception 'Order not found'; end if;
  if not (boh_is_team() or o.restaurant_id = boh_my_restaurant()) then raise exception 'not allowed'; end if;
  select jsonb_build_object(
    'order', jsonb_build_object('id', o.id, 'order_no', o.order_no, 'status', o.status, 'created_at', o.created_at, 'delivery_date', o.delivery_date,
       'delivered_at', o.delivered_at, 'total', o.total, 'notes', o.notes, 'payment_mode', o.payment_mode, 'payment_status', o.payment_status,
       'paid_at', o.paid_at, 'payment_ref', o.payment_ref, 'payment_method', coalesce(o.payment_method, o.payment_claim_method),
       'invoice_no', o.invoice_no, 'invoice_date', o.invoice_date, 'source', o.source),
    'restaurant', (select jsonb_build_object('name', r.name, 'address', r.address, 'gstin', r.gstin, 'phone', r.phone, 'email', r.email, 'contact', r.contact_name)
                     from boh_restaurants r where r.id = o.restaurant_id),
    'company', (select jsonb_build_object('name', s.company_name, 'address', s.company_address, 'gstin', s.company_gstin, 'email', coalesce(s.company_email, s.site_email),
                  'phone', coalesce(nullif(s.company_phone, ''), nullif(s.support_phone, ''), s.site_phone), 'logo', s.invoice_logo_url, 'terms', s.invoice_terms, 'upi', s.pay_upi_id, 'qr', s.pay_qr_url,
                  'bank_name', s.bank_name, 'account_name', s.bank_account_name, 'account_no', s.bank_account_no, 'ifsc', s.bank_ifsc, 'branch', s.bank_branch)
                  from boh_settings s where s.id = 1),
    'coordinator', (select jsonb_build_object('name', u.full_name, 'phone', u.phone) from boh_users u where u.id = o.coordinator_id),
    'lines', coalesce((select jsonb_agg(jsonb_build_object('product_id', i.product_id, 'product_name', i.product_name, 'category_name', i.category_name,
                 'unit', i.unit, 'qty', i.qty, 'unit_price', i.unit_price, 'line_total', i.line_total) order by i.category_name, i.product_name)
               from boh_order_items i where i.order_id = o.id), '[]'::jsonb)
  ) into res;
  return res;
end $$;
