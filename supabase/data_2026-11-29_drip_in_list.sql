-- 29 Nov 2026: Drip In ordering list (Drip_In_Inventory_Categorized.xlsx, 145 items). No vendors or prices given, so new items are "Price on request".
do $$ declare r uuid := '59e076d9-1db5-47d3-85d7-a93d80a6c259'; x record; v_pid uuid; v_cat uuid; n_link int := 0; n_new int := 0; n_dummy int := 0; created text := ''; linked text := '';
begin
  for x in select * from (values
(1,'Tissue paper','pack','Disposables',null,null),
(2,'Wooden spoons','pack','Disposables',null,null),
(3,'Forks','pack','Disposables','Fork',null),
(4,'Straws','pack','Disposables',null,null),
(5,'Paper cups','pack','Packaging',null,null),
(6,'Plastic cups','pack','Packaging',null,null),
(7,'Cup lids','pack','Packaging',null,null),
(8,'Paper plates','pack','Packaging',null,null),
(9,'Disposable bowls','pack','Packaging',null,null),
(10,'Waffle boxes','pack','Packaging',null,null),
(11,'Pancake box','pack','Packaging',null,null),
(12,'Waffle tray','pack','Packaging',null,null),
(13,'Big waffle box','pack','Packaging',null,null),
(14,'Small waffle box','pack','Packaging',null,null),
(15,'Pack of 4 box','pack','Packaging',null,null),
(16,'Waffle cake box','pack','Packaging','Waffle Cake Packing Box',null),
(17,'Big parcel bag','pack','Packaging',null,null),
(18,'Small parcel bag','pack','Packaging',null,null),
(19,'Transparent Drip In glass','nos','Packaging',null,null),
(20,'Ice cream cup','pack','Packaging','Ice Cream Cup',null),
(21,'Paper coffee glass','pack','Packaging',null,null),
(22,'Paper bags','pack','Packaging',null,null),
(23,'Aluminium foil','roll','Packaging',null,null),
(24,'Cling film','roll','Packaging',null,null),
(25,'Tissue holders','nos','Disposables',null,null),
(26,'Waffle cones','pack','Bakery',null,null),
(27,'Wooden skewers','pack','Disposables',null,null),
(28,'Lighter / matches','nos','Disposables',null,null),
(29,'Printer paper','pack','Disposables',null,null),
(30,'Disposable cap','pack','Disposables','Disposable cap',null),
(31,'TWC piping bag','pack','Packaging','TWC Piping bag',null),
(32,'Gloves','pair','Disposables',null,null),
(33,'Garbage bags - blue/black','roll','Packaging',null,null),
(34,'TWC tape','roll','Packaging','TWC Tape',null),
(35,'Coffee stirrer sticks','pack','Disposables','Coffee Stirrer Sticks','packet'),
(36,'Fork/knife/spoon packets','pack','Disposables',null,null),
(37,'Dip bowl','pack','Packaging','Dip Bowl',null),
(38,'Thick straws','pack','Disposables','Thick Straw',null),
(39,'300 ml straws','pack','Disposables','Straw 300 ML',null),
(40,'Gun square / fries stick','pack','Disposables','Gun square (Fries Stick)',null),
(41,'Dark compound chocolate','kg','Bakery','Dark Chocolate',null),
(42,'Milk compound chocolate','kg','Bakery',null,null),
(43,'White compound chocolate','kg','Bakery','White Chocolate',null),
(44,'Morde milk chocolate','units','Bakery',null,null),
(45,'Morde white chocolate','units','Bakery',null,null),
(46,'Morde dark chocolate','units','Bakery',null,null),
(47,'Dark chocolate filling','pack','Bakery',null,null),
(48,'Milk chocolate filling','pack','Bakery',null,null),
(49,'White chocolate filling','pack','Bakery',null,null),
(50,'Nutella filling','units','Bakery',null,null),
(51,'Nutella','jar','Bakery','Nutella jar',null),
(52,'Cotton candy filling','pack','Bakery',null,null),
(53,'Mint cookie','pack','Bakery',null,null),
(54,'Mint cookie blue','pack','Bakery',null,null),
(55,'Coffee filling','pack','Bakery',null,null),
(56,'Mango filling','pack','Bakery',null,null),
(57,'Blueberry filling','pack','Bakery','Blueberry Filling',null),
(58,'Strawberry filling','pack','Bakery','Strawberry Filling',null),
(59,'Pista magic filling','pack','Bakery',null,null),
(60,'Caramel filling','pack','Bakery',null,null),
(61,'Biscoff filling','pack','Bakery',null,null),
(62,'Cookie n cream filling','pack','Bakery',null,null),
(63,'Chocolate sauce','bottle','Bakery',null,null),
(64,'Chocolate syrup','bottle','Bakery',null,null),
(65,'Caramel syrup','bottle','Bakery',null,null),
(66,'Strawberry syrup','bottle','Bakery',null,null),
(67,'Vanilla syrup','bottle','Bakery',null,null),
(68,'Cinnamon syrup','bottle','Bakery',null,null),
(69,'Maple syrup','bottle','Bakery',null,null),
(70,'Garlic chilli spread','pack','Grocery & Dry Goods',null,null),
(71,'Chocolate chips','pack','Bakery',null,null),
(72,'Chocolate vermicelli','pack','Bakery',null,null),
(73,'Sprinkles','pack','Bakery',null,null),
(74,'Oreo / cookie crumbs','pack','Bakery',null,null),
(75,'Tiramisu ingredients','pack','Bakery',null,null),
(76,'Cocoa powder','pack','Bakery','Cocoa Powder',null),
(77,'Icing sugar','pack','Bakery',null,null),
(78,'Roasted almond','pack','Bakery','Roasted Almonds',null),
(79,'Walnuts','pack','Bakery',null,null),
(80,'Kunafa','pack','Bakery',null,null),
(81,'Vanilla waffle premix','pack','Bakery',null,null),
(82,'Red velvet premix','pack','Bakery',null,null),
(83,'Waffle batter / base','kg','Bakery',null,null),
(84,'New waffle & sandwich base','kg','Bakery','New Base (Waffle & Sandwich)',null),
(85,'All-purpose flour','kg','Grocery & Dry Goods',null,null),
(86,'Sugar','kg','Grocery & Dry Goods','Sugar',null),
(87,'Oil packet','pack','Grocery & Dry Goods',null,null),
(88,'Cooking oil','litre','Grocery & Dry Goods',null,null),
(89,'Vanilla essence','bottle','Bakery','Vanilla Essence',null),
(90,'Pancake base','pack','Bakery','Pancake Base',null),
(91,'Fresh cream','pack','Dairy',null,null),
(92,'Whipped cream','can','Dairy',null,null),
(93,'Coffee beans','kg','Beverages',null,null),
(94,'Espresso powder / coffee','pack','Beverages',null,null),
(95,'Cold brew coffee','bottle','Beverages',null,null),
(96,'Frappe powder - vanilla','pack','Beverages',null,null),
(97,'Basil syrup','bottle','Beverages',null,null),
(98,'Tea bags','box','Beverages',null,null),
(99,'Mojito mint syrup','bottle','Beverages',null,null),
(100,'Lemon juice','bottle','Beverages',null,null),
(101,'Orange juice','bottle','Beverages',null,null),
(102,'Soda water','bottle','Beverages',null,null),
(103,'Packaged drinking water','case','Water Bottles',null,null),
(104,'Coke / soft drinks','case','Beverages',null,null),
(105,'Ice cubes','bag','Beverages','Ice cubes',null),
(106,'Peach Tea Zone','bottle','Beverages',null,null),
(107,'Passion Blend Fruit','bottle','Beverages',null,null),
(108,'Strawberry Blend','bottle','Beverages',null,null),
(109,'Zone Green Apple','bottle','Beverages',null,null),
(110,'Zone Mojito','bottle','Beverages',null,null),
(111,'Zone Strawberry','bottle','Beverages',null,null),
(112,'Zone Watermelon','bottle','Beverages',null,null),
(113,'Zone Kala Khatta','bottle','Beverages',null,null),
(114,'Zone Blue Curacao','bottle','Beverages',null,null),
(115,'Tonic water','bottle','Beverages',null,null),
(116,'Ginger ale','bottle','Beverages',null,null),
(117,'Milk','litre','Grocery & Dry Goods','Milk',null),
(118,'French fries','pack','Frozen Foods','French Fries','pack'),
(119,'Nachos chips','pack','Grocery & Dry Goods',null,null),
(120,'Mayonnaise','jar','Grocery & Dry Goods',null,null),
(121,'BBQ sauce','bottle','Grocery & Dry Goods',null,null),
(122,'Peri-peri seasoning','pack','Grocery & Dry Goods',null,null),
(123,'Peri-peri sauce','bottle','Grocery & Dry Goods',null,null),
(124,'Tomato ketchup','bottle','Grocery & Dry Goods',null,null),
(125,'KitKat','pack','Grocery & Dry Goods',null,null),
(126,'Ferrero Rocher','pack','Grocery & Dry Goods',null,null),
(127,'Avocado','kg','Vegetables & Fruits',null,null),
(128,'Mushroom','kg','Vegetables & Fruits',null,null),
(129,'Onion','kg','Vegetables & Fruits','Onions',null),
(130,'Tomato','kg','Vegetables & Fruits','Tomato',null),
(131,'Capsicum','kg','Vegetables & Fruits','Capsicum',null),
(132,'Jalapenos','jar','Grocery & Dry Goods','Jalapeno','pack'),
(133,'Oreo biscuits','pack','Grocery & Dry Goods',null,null),
(134,'Mint cookie topping','pack','Grocery & Dry Goods',null,null),
(135,'Dishwash liquid','bottle','Cleaning & Housekeeping','Dishwash liquid',null),
(136,'Handwash','bottle','Cleaning & Housekeeping',null,null),
(137,'Surface cleaner','bottle','Cleaning & Housekeeping',null,null),
(138,'Glass cleaner (Colin)','bottle','Cleaning & Housekeeping','Glass cleaner',null),
(139,'Floor cleaner','bottle','Cleaning & Housekeeping','Floor cleaner',null),
(140,'Sanitizer','bottle','Cleaning & Housekeeping',null,null),
(141,'Cleaning cloth / microfiber','nos','Cleaning & Housekeeping',null,null),
(142,'Scrub pads','pack','Cleaning & Housekeeping',null,null),
(143,'Dishwashing gloves','pair','Cleaning & Housekeeping',null,null),
(144,'Lime squeeze','bottle','Beverages',null,null),
(145,'Chilli flakes','pack','Grocery & Dry Goods',null,null)
  ) t(sr, nm, unit, cat, target, tunit) order by sr loop
    v_pid := null;
    if x.target is not null then
      select p.id into v_pid from boh_products p
        where p.active and (lower(p.name) = lower(x.target))
        order by (x.tunit is not null and p.unit = x.tunit) desc, exists (select 1 from boh_vendor_rates vr where vr.product_id = p.id) desc, p.created_at
        limit 1;
      if v_pid is null then
        select p.id into v_pid from boh_restaurant_products rp join boh_products p on p.id = rp.product_id
          where p.active and lower(rp.display_name) = lower(x.target) limit 1;
      end if;
    end if;
    if v_pid is not null then
      insert into boh_restaurant_products (restaurant_id, product_id, active, display_name)
        select r, v_pid, true, case when lower(p.name) = lower(x.nm) then null else x.nm end from boh_products p where p.id = v_pid
        on conflict (restaurant_id, product_id) do update set active = true, display_name = excluded.display_name;
      -- the dummy Rs 10,000 placeholder becomes "price on request"
      update boh_vendor_rates vr set active = false, updated_at = now() from boh_vendors v
        where v.id = vr.vendor_id and vr.product_id = v_pid and vr.active and v.name ilike 'Dummy vendor%';
      get diagnostics n_dummy = row_count;
      n_link := n_link + 1;
    else
      if x.target is not null then linked := linked || ' notfound:' || x.target || ';'; end if;
      select id into v_cat from boh_categories where trim(name) = x.cat;
      if v_cat is null then raise exception 'category % missing', x.cat; end if;
      select id into v_pid from boh_products where lower(name) = lower(x.nm) and active limit 1;
      if v_pid is null then
        insert into boh_products (category_id, name, unit, active) values (v_cat, x.nm, x.unit, true) returning id into v_pid;
        n_new := n_new + 1;
      else
        n_link := n_link + 1; linked := linked || ' samename:' || x.nm || ';';
      end if;
      insert into boh_restaurant_products (restaurant_id, product_id, active) values (r, v_pid, true)
        on conflict (restaurant_id, product_id) do update set active = true;
    end if;
    -- make sure Drip In has a mark-up row for the category (category default)
    insert into boh_restaurant_category_margins (restaurant_id, category_id, margin_pct, active)
      select r, p.category_id, c.default_margin, true from boh_products p join boh_categories c on c.id = p.category_id where p.id = v_pid
      on conflict (restaurant_id, category_id) do nothing;
  end loop;
  raise notice 'linked % new % %', n_link, n_new, linked;
end $$;

select 'items ' || count(*) || ' | priced ' || count(b.product_id) || ' | on request ' || (count(*) - count(b.product_id)) as result
from boh_restaurant_products rp join boh_products p on p.id = rp.product_id
left join boh_product_best_rate b on b.product_id = p.id
where rp.restaurant_id = '59e076d9-1db5-47d3-85d7-a93d80a6c259' and rp.active and p.active;

-- also run (29 Nov): placeholder rates on Drip In items become "price on request" (also for The Waffle Co, which shares them)
update boh_vendor_rates vr set active = false, updated_at = now() from boh_restaurant_products rp
 where rp.product_id = vr.product_id and rp.restaurant_id = '59e076d9-1db5-47d3-85d7-a93d80a6c259' and vr.active and vr.rate = 10000;
