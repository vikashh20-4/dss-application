# Dss-app — Decision Support System (DSS)

This file holds the rules for how we build this app. Everyone (and Claude)
should follow these rules. Keep it simple. Keep it beautiful. Keep it light.

---

## 1. What this project is

- **DSS = Decision Support System.**
- We are building **two separate projects that look exactly the same**:
  - **Cocon DSS**
  - **Nasik DSS**
- The **UI is identical** for both. Only the **data is different**.
- Each project has its **own database** and its **own backend**.
- What the app does: **show details, show GIS map layers, and show the
  information for each layer.**

Because the two apps are identical, we do **not** copy-paste code twice.
We build **one app** and change its behaviour with **config files**.

---

## 2. The main idea: everything comes from config

Anything that is different between Cocon and Nasik must live in a **config
file**, never hard-coded inside a screen or a widget.

Put these in config:

- **Every text** shown on screen (titles, labels, button text, messages).
- **Every GIS layer** we load (name, type, style, source).
- **Every API endpoint** we call (base URL + each path).
- **App name, logo, colors / theme.**

Rule of thumb:
> If it could ever be different between Cocon and Nasik, it goes in config.

**Switching the app** from Cocon to Nasik should be a **one-line change**
(pick which config is active) — no other code changes.

---

## 3. Networking: one shared method, small child functions

We have **one** place that actually talks to the internet.

- Create a single **API client** with generic methods:
  `get()`, `post()`, `put()`, `delete()`.
- These generic methods handle the shared work **once**: base URL, headers,
  timeouts, turning the response into JSON, and error handling.
- For each real API call we write a **small child function** that just:
  1. picks the endpoint from config,
  2. passes the data,
  3. calls the shared `post()` (or `get()`),
  4. returns a clean result.

Example in words:
> `login()` is a tiny function. It does **not** write its own HTTP code.
> It calls the shared `post()` with the login endpoint from config.

So: **shared transport in one method, specific logic in many small functions.**

---

## 4. How we write code (very important)

- **Small components.** Each widget or file does **one** thing. If a file
  gets big, split it.
- **Easy language, easy words.** Name things so a **fresher developer** can
  read the code and understand it with no extra explanation.
  - Good: `loadLayers()`, `showLayerInfo()`, `AppButton`.
  - Avoid: clever short names, deep nesting, tricky one-liners.
- **Comments in plain words** where something is not obvious.
- **No unnecessary packages.** Every extra package makes the app heavier and
  slower to load. Prefer what Flutter already gives us. Only add a package
  when there is a real, clear reason, and note that reason here.
- **Beautiful UI.** Clean spacing, consistent colors from the theme, smooth
  and good-looking. Looks matter.

---

## 5. Folder structure (plan)

```
lib/
  main.dart                 # starts the app, loads the active config

  config/
    app_config.dart         # the model: what a config contains
    active_config.dart      # ONE line picks Cocon or Nasik
    cocon_config.dart       # Cocon: name, endpoints, layers, texts, theme
    nasik_config.dart       # Nasik: name, endpoints, layers, texts, theme

  core/
    network/
      api_client.dart       # the ONE shared get/post/put/delete
    theme/
      app_theme.dart        # colors, text styles (built from config)

  models/                   # plain data classes (Layer, LayerInfo, ...)

  services/                 # small child functions, one per API call
                            # (each one uses api_client)

  screens/                  # full pages the user sees

  widgets/                  # small reusable UI pieces (buttons, cards, ...)
```

Keep this shape. If we add something new, put it in the folder that fits.

---

## 6. Simple rules checklist

Before finishing any change, check:

- [ ] No text, endpoint, or layer is hard-coded — it comes from config.
- [ ] Any network call uses the shared API client, not its own HTTP code.
- [ ] Files and functions are small and do one thing.
- [ ] Names are clear enough for a fresher to understand.
- [ ] No new package was added without a written reason.
- [ ] The UI looks clean and uses the theme (no random colors/sizes).
- [ ] Switching Cocon <-> Nasik still needs only the one-line config change.

---

## 7. Packages we use (and why)

Keep this list short. Add a row only with a real reason.

- **http** — the official Dart HTTP package. Flutter has no built-in
  cross-platform HTTP client (`dart:io` does not work on web). Used only
  inside `core/network/api_client.dart`.
- **flutter_map** — an interactive map. Flutter has no built-in map, and
  showing GIS map layers is the core job of this app. Open-source, needs no
  API key. Used on the Map screen.
- **latlong2** — the `LatLng` coordinate type that `flutter_map` needs.
- **fl_chart** — time-series charts on the station data screens (RTDAS water
  level / rainfall trends, forecast flow rate). Flutter has no built-in chart,
  and the DSS portal shows these as interactive line/area charts. Used only in
  the station detail screens.
- **shared_preferences** — stores the user's favourite stations on the device
  so they persist across app restarts. Flutter has no built-in persistent
  key/value store; this is the official plugin. Used only by
  `core/favourites_store.dart`.
- **flutter_secure_storage** — keeps the login (access + refresh token) in the
  phone's encrypted storage so the user stays signed in between launches.
  `shared_preferences` is plain text, which is not safe for tokens. Used only
  by `core/session_store.dart`.
- **vector_map_tiles / vector_map_tiles_pmtiles / pmtiles /
  vector_tile_renderer** — render the PMTiles vector layers (rivers, basins,
  boundaries) on mobile. Isolated behind a conditional import so the web build
  (which cannot use `dart:io`) falls back to a no-op.

The **Inter** font (from the design) is bundled as an asset in
`assets/fonts/`, so it needs **no package**.

Design tokens live in `core/theme/`:
`app_colors.dart` (colors), `app_dimens.dart` (spacing, radius, sizes),
`app_text_styles.dart` (Inter text styles). `app_theme.dart` builds the
light and dark `ThemeData` from these and from the active config.

---

## 8. Useful commands

```bash
# run on web
flutter run -d chrome

# run on a connected Android device
flutter run

# check the setup
flutter doctor
```
