# Flutter Auth v5 (JWT persistence + demo fallback)

## What this adds
- Real **register** and **login** that call your FastAPI endpoints.
- Stores `token` and `user_id` with `shared_preferences`.
- **Demo fallback**: set `demoMode = true` in `lib/api_client.dart` to bypass network.
- **Logout**: Dashboard app bar → Logout icon (clears stored token and returns to Home).

## Run
```bash
flutter pub get
flutter run -d chrome
```
For Android emulator, set `baseUrl` to `http://10.0.2.2:8000`.

## Files
- `lib/api_client.dart` — auth + token persistence + data fetch
- `lib/screens/home_screen.dart` — Home (Create / Sign in / Continue demo)
- `lib/screens/auth_create.dart` — Register
- `lib/screens/auth_login.dart` — Login
- `lib/screens/dashboard.dart` — Dashboard with ring + trends and Logout
- `lib/widgets/*` — glass & neon ring
