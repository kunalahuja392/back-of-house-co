-- 28 Nov 2026: Katmandu review changes from Kunal (vendors, rates, Kinley / Bisleri water).
do $$ declare r uuid := '350f7f60-514b-4926-a4ff-9d3f62ab3e72'; v_pid uuid; v_vid uuid; v_cat uuid; v_new uuid; msg text := ''; nm text;
begin
  -- vendors (reuse an existing one when the name already matches)
  foreach nm in array array['Kamdeno','Hotel Partner','Deepak Foods'] loop
    if not exists (select 1 from boh_vendors where lower(name) like lower(nm)||'%') then
      insert into boh_vendors (name, phones, delivery_style, active, approval, notes)
        values (nm, '{}', 'vendor_delivers', true, 'approved', 'Added from Katmandu review (28 Nov 2026).');
      msg := msg || ' new vendor ' || nm || ';';
    end if;
  end loop;

  -- helper: set one vendor as the only active rate for a Katmandu item
  create temp table _chg (item text, vendor text, rate numeric, keep_others boolean) on commit drop;
  insert into _chg values
    ('Paneer', 'Kamdeno', 300, false),
    ('Milk', 'Kamdeno', 62, false),
    ('French fries 11 mm', 'Hotel Partner', 380, false),
    ('Prawns', 'Deepak Foods', 700, false),
    ('Bread crumbs (Crown)', 'AMIT RAJ KIRANA', 130, false);

  for nm in select item from _chg loop
    select p.id into v_pid from boh_restaurant_products rp join boh_products p on p.id = rp.product_id
      where rp.restaurant_id = r and rp.active and coalesce(rp.display_name, p.name) = nm;
    if v_pid is null then raise exception 'item not found: %', nm; end if;
    select v.id into v_vid from boh_vendors v, _chg c where c.item = nm and lower(v.name) like lower(c.vendor)||'%' order by v.active desc limit 1;
    update boh_vendor_rates set active = false, updated_at = now() where product_id = v_pid and vendor_id <> v_vid;
    insert into boh_vendor_rates (vendor_id, product_id, rate, active, updated_at)
      select v_vid, v_pid, c.rate, true, now() from _chg c where c.item = nm
      on conflict (vendor_id, product_id) do update set rate = excluded.rate, active = true, updated_at = now();
    msg := msg || ' ' || nm || ' ok;';
  end loop;

  -- water: existing items become Kinley (Kuber Sales); new Bisleri items from New Royal Food Services
  select p.id, p.category_id into v_pid, v_cat from boh_restaurant_products rp join boh_products p on p.id = rp.product_id
    where rp.restaurant_id = r and coalesce(rp.display_name, p.name) = 'Water bottle 500 ml';
  update boh_products set name = 'Kinley water bottle 500 ml', unit = 'case of 24 (500 ml)' where id = v_pid;
  update boh_restaurant_products set display_name = null where restaurant_id = r and product_id = v_pid;
  update boh_vendor_rates set active = false, updated_at = now() where product_id = v_pid;
  insert into boh_vendor_rates (vendor_id, product_id, rate, active, updated_at)
    values ((select id from boh_vendors where name like 'Kuber Sales%' limit 1), v_pid, 146, true, now())
    on conflict (vendor_id, product_id) do update set rate = 146, active = true, updated_at = now();

  select p.id into v_pid from boh_restaurant_products rp join boh_products p on p.id = rp.product_id
    where rp.restaurant_id = r and coalesce(rp.display_name, p.name) = 'Water bottle 1 L';
  update boh_products set name = 'Kinley water bottle 1 L', unit = 'case of 12 (1 L)' where id = v_pid;
  update boh_restaurant_products set display_name = null where restaurant_id = r and product_id = v_pid;
  update boh_vendor_rates set active = false, updated_at = now() where product_id = v_pid;
  insert into boh_vendor_rates (vendor_id, product_id, rate, active, updated_at)
    values ((select id from boh_vendors where name like 'Kuber Sales%' limit 1), v_pid, 141, true, now())
    on conflict (vendor_id, product_id) do update set rate = 141, active = true, updated_at = now();

  foreach nm in array array['Bisleri water bottle 500 ml|case of 24 (500 ml)|146','Bisleri water bottle 1 L|case of 12 (1 L)|141'] loop
    v_new := null;
    select id into v_new from boh_products where name = split_part(nm,'|',1);
    if v_new is null then
      insert into boh_products (category_id, name, unit, active) values (v_cat, split_part(nm,'|',1), split_part(nm,'|',2), true) returning id into v_new;
    end if;
    insert into boh_restaurant_products (restaurant_id, product_id, active) values (r, v_new, true)
      on conflict (restaurant_id, product_id) do update set active = true;
    insert into boh_vendor_rates (vendor_id, product_id, rate, active, updated_at)
      values ((select id from boh_vendors where name like 'New Royal Food Services%' limit 1), v_new, split_part(nm,'|',3)::numeric, true, now())
      on conflict (vendor_id, product_id) do update set rate = excluded.rate, active = true, updated_at = now();
  end loop;
  msg := msg || ' water ok';
  raise notice 'DONE %', msg;
end $$;

select coalesce(rp.display_name, p.name) || ' | ' || p.unit || ' | ' || v.name || ' | ' || b.rate as result
from boh_restaurant_products rp join boh_products p on p.id = rp.product_id
join boh_product_best_rate b on b.product_id = p.id join boh_vendors v on v.id = b.vendor_id
where rp.restaurant_id = '350f7f60-514b-4926-a4ff-9d3f62ab3e72' and rp.active
  and (p.name ilike '%water bottle%' or p.name in ('Paneer','Milk','French fries 11 mm','Prawns','Bread crumbs (Crown)'))
order by 1;
