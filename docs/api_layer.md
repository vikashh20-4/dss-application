# Backend API layer

How the Flutter app talks to the backend. Keep it simple: **one shared
transport, small method files, tiny child functions per call, URL from env.**
We **only consume** the backend APIs — we never change them.

---

## 1. Where the URL lives (env, not hard-coded)

The server address is **not** written inside the app. It comes from the build
environment, with a local-dev default.

`lib/core/network/api_env.dart`:

```dart
static const String baseUrl = String.fromEnvironment(
  'API_BASE_URL', defaultValue: 'http://127.0.0.1:8000');
static const String apiPrefix = String.fromEnvironment(
  'API_PREFIX', defaultValue: '/api/v1');
```

Pass real values at build/run time:

```bash
flutter run -d chrome --dart-define=API_BASE_URL=https://konkan.famsds.com
flutter build apk  --dart-define=API_BASE_URL=https://nashik-godavari-dss.famsds.com
```

Full URL = `baseUrl` + `apiPrefix` + endpoint path (e.g.
`http://127.0.0.1:8000` + `/api/v1` + `/auth/login`).

---

## 2. Folder structure

```
lib/core/network/
  api_env.dart       # base URL + prefix (from env) — the ONLY place the URL lives
  api_headers.dart   # builds headers; holds the auth token (ApiHeaders.token)
  api_sender.dart    # the ONE shared engine: URL build, timeout, JSON, errors
  get_request.dart   # getRequest(path, {query})
  post_request.dart  # postRequest(path, {body})
  put_request.dart   # putRequest(path, {body})
  delete_request.dart# deleteRequest(path)

lib/models/api_result.dart   # ApiResult: { ok, statusCode, data, error }
lib/services/<feature>.dart  # small child functions, one per real API call
lib/config/*.dart            # endpoint PATHS (per app), e.g. 'login' -> '/auth/login'
```

**Each HTTP method is its own small file.** They all call the same
`sendRequest()` engine, so the shared work (timeout, decode, error reading) is
written once.

---

## 3. The flow of one call

```
Screen  ->  Service (child fn)  ->  method file  ->  api_sender  ->  ApiResult
login_screen   auth_service.login   postRequest    sendRequest     {ok,data,error}
```

- **Screen** collects input and shows the result.
- **Service** picks the endpoint path from config and calls a method file.
- **Method file** (`postRequest`, `getRequest`, …) builds the request.
- **api_sender** runs it, applies the timeout, decodes JSON, and returns a
  clean `ApiResult`.

---

## 4. Endpoint paths come from config

Only the **paths** are in config; the base URL is in env.

`lib/config/cocon_config.dart`:

```dart
api: ApiConfig(endpoints: {
  'login':  '/auth/login',
  'signup': '/auth/signup',
  'logout': '/auth/logout',
  'stations': '/rtdas-stations/latest',
  // ...
}),
```

Read a path with `activeConfig.api.path('login')` (it throws a clear error if
the name is missing).

---

## 5. The auth token

After a successful login the token is stored once:

```dart
ApiHeaders.token = data['access_token'];
```

Every later request automatically adds `Authorization: Bearer <token>`.
`logout()` sets it back to `null`.

---

## 6. Login — the backend contract

`POST /api/v1/auth/login`

Request body:
```json
{ "email": "user@agency.gov", "password": "secret" }
```

Success `200`:
```json
{ "access_token": "…", "token_type": "bearer", "status": "…", "message": "…" }
```

Wrong credentials `401`:
```json
{ "detail": "Invalid credentials" }
```

Missing/invalid fields `422`:
```json
{ "detail": [ { "msg": "…", "loc": ["body","email"] } ] }
```

`api_sender.readError()` reads `detail` (string or list) so the screen shows a
friendly message such as **"Invalid credentials"**.

Other auth endpoints already wired in `auth_service.dart`:
`signup` (`/auth/signup`), `logout` (`/auth/logout`). `refresh`
(`/auth/refresh`) path is in config, ready to add when needed.

---

## 7. How to add a new API call

1. Add the path to `config/*.dart` `endpoints`, e.g. `'alerts': '/alerts'`.
2. Add a tiny function in the right `services/<feature>.dart`:

   ```dart
   Future<ApiResult> loadStations() {
     return getRequest(activeConfig.api.path('stations'));
   }
   ```
3. Call it from the screen, check `result.ok`, then read `result.data` or show
   `result.error`.

That's it — no HTTP code outside `core/network/`.

---

## 8. Running against the backend (and CORS)

- Backend runs at `http://127.0.0.1:8000` (FastAPI, prefix `/api/v1`).
- **Web only:** the browser enforces CORS. The backend's `ALLOWED_ORIGINS`
  allows `http://localhost:3000` (and the two production domains). So for web
  testing, run the Flutter app on **port 3000**:

  ```bash
  flutter run -d chrome --web-port 3000 --dart-define=API_BASE_URL=http://127.0.0.1:8000
  ```

  Android and desktop builds are **not** affected by CORS.
- We do **not** modify the backend; if another web origin is needed, that is a
  backend config change on their side.

---

## Weather forecasting (through the backend proxy)

The app shows rainfall and point forecasts, but it **never calls the weather
service directly** — every request goes through the backend's `/wms/...` proxy,
exactly like the existing web frontend. We only consume these endpoints.

**Endpoints** (in each config's `endpoints` map; shared defaults in
`WeatherConfig` / `defaultWeatherConfig`):

| Name | Path | Used for |
|------|------|----------|
| `wmsRainfallTiles` | `/wms/tiles/{provider}/{layer}/{z}/{x}/{y}.png?time=<ISO>` | rainfall overlay tiles |
| `wmsLatestTime` | `/wms/latest-time?provider=<p>` | newest forecast step available |
| `wmsForecast` | `/wms/forecast` (POST) | point forecast for a lat/lng |

**Settings** live in config, not in code: `provider` (`gfs`), `rainfallLayer`
(`rainfall`), `tileOpacity`, `minZoom`/`maxZoom`.

**Code:**

- `lib/services/weather_service.dart` — small child functions:
  - `rainfallTileUrlTemplate(time)` builds the tile URL (keeps `{z}/{x}/{y}`).
  - `rainfallTileHeaders()` adds the Bearer token for tile requests.
  - `fetchLatestWeatherTime()` → caps the overlay to a real step.
  - `fetchPointForecast(lat, lng)` → `POST /wms/forecast` with the same body
    the web app sends (`operation`, `location`, `variables`, `time`, `options`).
  - `parsePointForecast(data)` → `List<WeatherPoint>`.
- `lib/models/weather.dart` — `WeatherPoint` (time, rainfall, temperature,
  humidity, windSpeed), all nullable.

**UI:**

- Map screen: a cloud toggle turns on the rainfall overlay; while on, tapping
  the map fetches that point's forecast (`WeatherForecastCard`).
- More screen: `WeatherPanel` shows the region-center forecast.
- Both reuse `WeatherBody`, which renders loading, an "unavailable" state (when
  the proxy or weather service is down), or the four current-condition tiles.

**Upstream note:** the proxy forwards to the weather service configured in the
backend's `.env` (`WMS_URL`). If that service is down, the proxy returns an
error and the app shows the "unavailable" state — no crash.
