# Facebook ad creative templates

Open these HTML files in a browser and export as PNG for Meta Ads Manager.

## Files

| File | Canvas | Best for |
|------|--------|----------|
| `ad-square.html` / `ad-square.png` | 1080×1080 | Facebook/Instagram feed (square) |
| `ad-landscape.html` / `ad-landscape.png` | 1200×628 | Link ads, landscape placements |

Ready-to-upload PNGs are included. Re-export from the HTML if you change copy.

Both use the site logo from `../assets/logo.png` and match the catXapp dark theme.

## Export as PNG (Mac)

1. Open the file in **Chrome** or **Safari**
2. **Do not resize the window** — each page is fixed to ad dimensions
3. Screenshot:
   - **Chrome:** DevTools (⌥⌘I) → ⋮ → **Capture screenshot** (with page selected), or use a full-page capture extension at exact size
   - **Safari:** File → Export as PDF, then convert; or use **⌘⇧4** then Space to capture the window if it matches canvas size
4. Easiest reliable method — Chrome from terminal:

```bash
# Install once: brew install --cask google-chrome
# From repo root, with a local server running:
cd website && python3 -m http.server 8080
```

Then open `http://localhost:8080/marketing/ad-square.html` and use Chrome DevTools device toolbar set to the exact pixel dimensions, or a headless capture:

```bash
"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
  --headless --screenshot=ad-square.png \
  --window-size=1080,1080 \
  "http://localhost:8080/marketing/ad-square.html"
```

Repeat for `ad-landscape.html` with `--window-size=1200,628`.

## Optional: add Simulator screenshots

For carousel ads, capture app screens per [`docs/APP_STORE_CONNECT.md`](../../docs/APP_STORE_CONNECT.md) (search, cart, pricing). Upload those directly in Ads Manager alongside these branded templates.

## Full ads guide

[`docs/FACEBOOK_ADS.md`](../../docs/FACEBOOK_ADS.md)
