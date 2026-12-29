# Facebook / Meta Paid Ads (Pre-Launch Waitlist)

Drive scrap-yard and converter buyers to **https://catxapp.com** while the app is pre-launch. Signups go through your existing waitlist → Google Sheet workflow.

**Related:** [`DOMAIN_SETUP.md`](DOMAIN_SETUP.md) · [`LAUNCH_DAY.md`](LAUNCH_DAY.md) · [`../website/README.md`](../website/README.md)

---

## Quick checklist

### You (Meta accounts)

- [ ] Facebook Page created — **CatXapp** with logo and `https://catxapp.com` link
- [ ] Meta Business Portfolio created at [business.facebook.com](https://business.facebook.com)
- [ ] Ad Account created with **USD** currency and payment method added
- [ ] Instagram connected (optional)
- [ ] Domain `catxapp.com` verified in Business Settings → Brand safety → Domains (DNS TXT)

### Site (before spending)

- [ ] `https://catxapp.com` loads on mobile
- [ ] Waitlist form submits and Google Sheet receives entries
- [ ] Email notifications on for new waitlist responses
- [ ] Meta Pixel ID set in [`website/site-config.js`](../website/site-config.js) (see below)
- [ ] Privacy policy mentions Meta Pixel ([`website/privacy.html`](../website/privacy.html))

### Campaign

- [ ] Ad images exported from [`website/marketing/`](../website/marketing/) (or Simulator screenshots)
- [ ] Campaign live in Ads Manager — objective **Leads** or **Traffic**
- [ ] Destination URL uses UTM tags (see below)
- [ ] At least 2 ad variants for A/B test

---

## Phase 1 — Meta account setup (~30–45 min)

Use a personal Facebook profile you control long-term as admin.

### 1. Facebook Page

1. [facebook.com/pages/create](https://www.facebook.com/pages/create)
2. **Business or Brand** → Name: **CatXapp**
3. Category: **Software** or **Business service**
4. Profile photo: [`website/assets/logo.png`](../website/assets/logo.png)
5. Website: `https://catxapp.com`
6. Short description: *Fast catalytic converter price lookup for iPhone. Live PGM-adjusted pricing, cart tools, and margin control.*

Pin an organic post before running ads:

> CatXapp is coming soon for iPhone — built for scrap yards and converter buyers. Join the waitlist for launch day: catxapp.com

### 2. Meta Business Portfolio

1. [business.facebook.com](https://business.facebook.com) → **Create account**
2. Business name: **CatXapp** (or your legal entity)
3. **Settings → Accounts → Pages** — add your Page

### 3. Ad Account + payment

1. Business Settings → **Ad accounts** → **Add** → Create new
2. Time zone: yours · Currency: **USD**
3. Add credit/debit card under **Payment settings**

### 4. Domain verification (for Pixel)

1. Business Settings → **Brand safety → Domains** → **Add** → `catxapp.com`
2. Copy the **TXT** record Meta provides
3. Add it at your domain registrar (same DNS panel as GitHub Pages in [`DOMAIN_SETUP.md`](DOMAIN_SETUP.md))
4. Click **Verify** in Meta (may take up to 48 hours)

### 5. Meta Pixel

1. [business.facebook.com/events_manager](https://business.facebook.com/events_manager) → **Connect data sources** → **Web** → **Meta Pixel**
2. Name: `CatXapp Website`
3. Copy the **Pixel ID** (numeric, e.g. `123456789012345`)
4. Edit [`website/site-config.js`](../website/site-config.js):

```javascript
window.SITE_CONFIG = {
  launched: false,
  appStoreURL: "https://apps.apple.com/app/id0000000000",
  metaPixelId: "YOUR_PIXEL_ID_HERE"
};
```

5. Commit and push — GitHub Pages redeploys
6. In Events Manager → **Test events**, open `https://catxapp.com` and submit a test waitlist signup — confirm **PageView** and **Lead** events

**Do not commit real Pixel IDs to public repos if you prefer** — set it only in your deployed copy, or use a private deploy branch.

---

## Phase 2 — Campaign structure (Ads Manager)

### Recommended first campaign

| Setting | Value |
|---------|--------|
| Objective | **Leads** (preferred) or **Traffic** if Lead setup is blocked |
| Conversion location | **Website** → `https://catxapp.com` |
| Special ad category | **None** |
| Daily budget | **$10–20** test for 7–14 days |
| Placements | **Advantage+ placements** (Facebook + Instagram) |
| Optimization | **Leads** (with Pixel) or **Landing page views** |

### Audience

| Field | Value |
|-------|--------|
| Location | United States (or primary states: TX, CA, OH, MI) |
| Age | 25–65+ |
| Interests | Scrap metal, metal recycling, auto salvage, junkyard, catalytic converter, precious metals |
| Advantage+ audience | **Off** for first test |

Ad set name: `Waitlist_US_ScrapYards_v1`

### Click-by-click (Ads Manager)

1. [adsmanager.facebook.com](https://adsmanager.facebook.com) → **Create**
2. Choose **Leads** → Continue
3. Campaign name: `CatXapp Waitlist v1`
4. Turn off **Advantage campaign budget** if you want fixed daily budget per ad set
5. Ad set:
   - Conversion location: **Website**
   - Performance goal: **Maximize number of conversion leads** (or landing page views)
   - Pixel: select your CatXapp Pixel · Event: **Lead**
   - Budget: $10/day · Start date: today
   - Audience as above
6. Ad:
   - Identity: CatXapp Page (+ Instagram if connected)
   - Format: **Single image** or **Carousel**
   - Upload creative from [`website/marketing/`](../website/marketing/)
   - Paste copy from [Ad copy](#ad-copy) below
   - Destination: UTM link below
   - CTA: **Sign Up**
7. **Publish**

---

## Ad copy

### Primary text — Variant A (pain point)

```
Still guessing converter prices at the scale? CatXapp gives fast ACC code lookup with live PGM-adjusted pricing — cart, margin control, and PDF export. iPhone only. Join the waitlist for launch.

Prices are estimates based on catalog data and live metal markets. Always verify before buying.
```

### Primary text — Variant B (value / trial)

```
The affordable catalytic converter pricing app for yards and buyers. 20,000+ codes, live platinum/palladium/rhodium pricing, built for the field. Get notified when CatXapp hits the App Store — 7-day free trial at launch.

Prices are estimates based on catalog data and live metal markets. Always verify before buying.
```

### Headlines (pick one)

- `CatXapp — converter pricing`
- `Join the CatXapp waitlist`
- `Live PGM converter prices`

### Description

```
catxapp.com — iPhone app for scrap yards
```

### Destination URLs (UTM-tagged)

| Ad variant | URL |
|------------|-----|
| Default | `https://catxapp.com?utm_source=facebook&utm_medium=paid&utm_campaign=waitlist_v1` |
| Creative A | `https://catxapp.com?utm_source=facebook&utm_medium=paid&utm_campaign=waitlist_v1&utm_content=variant_a` |
| Creative B | `https://catxapp.com?utm_source=facebook&utm_medium=paid&utm_campaign=waitlist_v1&utm_content=variant_b` |

---

## Creative assets

Pre-built screenshot templates (open in browser, export as PNG):

| File | Size | Use |
|------|------|-----|
| [`website/marketing/ad-square.png`](../website/marketing/ad-square.png) | 1080×1080 | Feed / square placements |
| [`website/marketing/ad-landscape.png`](../website/marketing/ad-landscape.png) | 1200×628 | Link ads / landscape |
| HTML sources | same sizes | Edit copy, then re-export per [`marketing/README.md`](../website/marketing/README.md) |

See [`website/marketing/README.md`](../website/marketing/README.md) for export steps.

**Also strong:** Simulator screenshots (iPhone 17 Pro Max) — search with results, PGM strip, cart. See screenshot list in [`APP_STORE_CONNECT.md`](APP_STORE_CONNECT.md).

---

## Metrics (first week)

| Metric | Rough target |
|--------|----------------|
| CPC (link click) | $0.50–$2.50 |
| CTR | > 1% |
| Cost per waitlist signup | Learn baseline; no fixed CPA yet |
| Frequency | If > 3, refresh creative |

**Pause or fix if:** zero sheet signups after 50+ clicks, high bounce on mobile, or ad disapproval (avoid “guaranteed prices” claims).

Track signups in your Google Sheet; compare daily volume to ad spend.

---

## After App Store launch

1. Set `launched: true` and real App Store URL in [`website/site-config.js`](../website/site-config.js)
2. Pause waitlist campaign
3. New campaign: **App promotion** → iOS → App Store link
4. Email waitlist using template in [`LAUNCH_DAY.md`](LAUNCH_DAY.md)
5. Post organically in yard Facebook groups

---

## Do not

- Share Meta login credentials with third parties
- Use **Meta Instant Forms** unless you want leads outside your Google Sheet
- Run **App Install** ads before the app is live on the App Store
- Claim guaranteed or official ACC pricing — use estimate disclaimer
