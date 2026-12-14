-- ALISHA STORE: run this whole file once in Supabase > SQL Editor.
create table settings(
  id int primary key check(id=1), store_name text default 'ALISHA STORE', tagline text default 'Everyday pieces, chosen with care',
  whatsapp text default '', email text default '', phone text default '', address text default '', currency text default 'Rs',
  logo_url text, banners text[] default '{}', categories text[] default '{}',
  instagram text default '', facebook text default '', tiktok text default '', youtube text default '',
  shipping_charge numeric default 0, free_shipping_over numeric default 0);
insert into settings(id) values(1);

create table products(
  id uuid primary key default gen_random_uuid(), name text not null, description text default '', category text default '',
  price numeric not null check(price>=0), sale_price numeric check(sale_price>=0),
  sizes text[] default '{}', colors text[] default '{}', images text[] default '{}',
  stock int default 10, in_stock boolean default true, featured boolean default false, best_seller boolean default false,
  created_at timestamptz default now());

create table orders(
  id bigint generated always as identity primary key, customer_name text, phone text, address text, items jsonb,
  subtotal numeric, shipping numeric, total numeric,
  status text default 'Pending' check(status in('Pending','Confirmed','Shipped','Delivered','Cancelled')),
  created_at timestamptz default now());

create table reviews(id bigint generated always as identity primary key, name text, body text, rating int default 5, visible boolean default true, created_at timestamptz default now());
create table subscribers(id bigint generated always as identity primary key, email text unique, created_at timestamptz default now());
create table admins(user_id uuid primary key references auth.users on delete cascade);

create function is_admin() returns boolean language sql security definer stable set search_path=public as
$$ select exists(select 1 from public.admins where user_id=auth.uid()) $$;

alter table settings enable row level security; alter table products enable row level security;
alter table orders enable row level security; alter table reviews enable row level security;
alter table subscribers enable row level security; alter table admins enable row level security;

create policy "public read" on settings for select using(true);
create policy "public read" on products for select using(true);
create policy "public read" on reviews for select using(visible or is_admin());
create policy "admin all" on settings for all using(is_admin()) with check(is_admin());
create policy "admin all" on products for all using(is_admin()) with check(is_admin());
create policy "admin all" on orders for all using(is_admin()) with check(is_admin());
create policy "admin all" on reviews for all using(is_admin()) with check(is_admin());
create policy "anyone subscribes" on subscribers for insert with check(email ~* '^[^@ ]+@[^@ ]+\.[^@ ]+$');
create policy "admin read" on subscribers for select using(is_admin());
create policy "own row" on admins for select using(user_id=auth.uid());

-- Customers can only place orders through this function. Prices are read from the database, never trusted from the browser.
create function place_order(p_name text,p_phone text,p_address text,p_items jsonb) returns bigint
language plpgsql security definer set search_path=public as $$
declare it jsonb; pr products%rowtype; q int; unit numeric; lines jsonb:='[]'; sub numeric:=0; ship numeric; fs numeric; oid bigint;
begin
  if length(trim(coalesce(p_name,'')))<2 or length(trim(coalesce(p_phone,'')))<7 or length(trim(coalesce(p_address,'')))<10 then
    raise exception 'Please enter your name, phone number and full address'; end if;
  if jsonb_array_length(p_items) not between 1 and 30 then raise exception 'Your cart is empty'; end if;
  for it in select * from jsonb_array_elements(p_items) loop
    select * into pr from products where id=(it->>'id')::uuid for update;
    if not found then raise exception 'A product in your order is no longer available'; end if;
    q:=greatest(least((it->>'qty')::int,50),1);
    if not pr.in_stock or pr.stock<q then raise exception '% is out of stock or has fewer than % left',pr.name,q; end if;
    unit:=case when pr.sale_price is not null and pr.sale_price<pr.price then pr.sale_price else pr.price end;
    sub:=sub+unit*q;
    lines:=lines||jsonb_build_array(jsonb_build_object('name',pr.name,'price',unit,'qty',q,'size',left(it->>'size',40),'color',left(it->>'color',40)));
    update products set stock=stock-q, in_stock=(stock-q)>0 where id=pr.id;
  end loop;
  select coalesce(shipping_charge,0),coalesce(free_shipping_over,0) into ship,fs from settings where id=1;
  if fs>0 and sub>=fs then ship:=0; end if;
  insert into orders(customer_name,phone,address,items,subtotal,shipping,total)
  values(left(trim(p_name),100),left(trim(p_phone),30),left(trim(p_address),500),lines,sub,ship,sub+ship) returning id into oid;
  return oid;
end $$;
grant execute on function place_order(text,text,text,jsonb) to anon,authenticated;

-- Image storage (public to view, only the owner can upload)
insert into storage.buckets(id,name,public) values('store-images','store-images',true) on conflict do nothing;
create policy "owner uploads" on storage.objects for insert to authenticated with check(bucket_id='store-images' and is_admin());
create policy "owner updates" on storage.objects for update to authenticated using(bucket_id='store-images' and is_admin());
create policy "owner deletes" on storage.objects for delete to authenticated using(bucket_id='store-images' and is_admin());
