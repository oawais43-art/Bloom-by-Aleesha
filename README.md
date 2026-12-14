# ALISHA STORE: setup guide

Files: `index.html` (store), `admin.html` (owner dashboard), `config.js`, `schema.sql`. No build step.

## 1. Database, image storage and login (Supabase, free plan is enough)
1. Create an account and a new project at supabase.com.
2. Open **SQL Editor**, paste all of `schema.sql`, press **Run**. This creates the tables, security rules, image bucket and the order function.
3. Open **Authentication > Providers > Email** and turn **off** "Allow new users to sign up".
4. Open **Authentication > Users > Add user**, enter your email and a strong password, tick "Auto confirm".
5. Back in **SQL Editor**, run this with your email to make that account the owner:
   `insert into admins(user_id) select id from auth.users where email='YOU@EXAMPLE.COM';`
6. Open **Project Settings > API**. Copy the Project URL and the `anon public` key into `config.js`. Never copy the `service_role` key anywhere.

## 2. Put the website online
Upload this folder to Netlify (drag and drop at app.netlify.com/drop), Vercel or Cloudflare Pages. Add your domain there if you have one.

## 3. First run (from your phone)
Open `yourdomain/admin.html`, log in, then in **Settings** add your WhatsApp number (country code, digits only), logo, banners and categories. Then add products in **Products**. Photos upload straight from your gallery.

## How it stays secure
- Customers can read products and settings, and can only create orders through the `place_order` function, which reads prices from the database.
- Orders, subscribers and all edits are visible only to the account listed in `admins`. Image uploads are owner-only.
- The anon key in `config.js` is designed to be public. The admin password is never stored in the code.

## Good to know
- Stock reduces when an order is placed. If you cancel an order, raise that product's stock again in Products.
- Policy pages (Shipping, Returns, Privacy, Terms) are sensible starter text in `index.html` under `PG`. Review them and adjust the 7-day return window to your real policy.
- Cart and wishlist are kept in each customer's browser; orders, products and settings are all in the database.
- Page addresses use `#` links, which work everywhere but give weaker per-product search listing than server-rendered pages.
