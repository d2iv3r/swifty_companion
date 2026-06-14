# Swifty Companion (Flutter)

A mobile app to look up 42 students' profiles via the 42 intranet API.

## Setup

1. **Create a 42 OAuth app**: https://profile.intra.42.fr/oauth/applications
   - Scope: `public`
   - Grant type used: `client_credentials` (app-level token, not user login)

2. **Configure credentials**:
   ```bash
   cp .env.example .env
   ```
   Edit `.env` and fill in `FORTYTWO_CLIENT_ID` and `FORTYTWO_CLIENT_SECRET`.
   `.env` is git-ignored — never commit real credentials.

3. **Install dependencies**:
   ```bash
   flutter pub get
   ```

4. **Run**:
   ```bash
   flutter run
   ```

## Project structure

```
lib/
  main.dart          # App entry point, theming, loads .env
  api_service.dart    # OAuth2 token management (cache + auto-refresh) + 42 API calls
  search_view.dart     # View 1: login search, error handling
  profile_view.dart    # View 2: profile details, skills, projects
```

## Requirements mapping

| Requirement | Implementation |
|---|---|
| At least 2 views | `SearchView` + `ProfileView` |
| Error handling (not found, network, etc.) | `ApiException` + `ApiErrorType` in `api_service.dart`, surfaced as inline error banners in `SearchView` |
| Second view shows login info if exists | `ProfileView` built from `/v2/users/:login` response |
| ≥4 details + profile picture | Name, login, email, mobile, level, location, wallet, correction points, pool, plus avatar (`CachedNetworkImage`) |
| Skills with level & percentage | `_buildSkillsCard`, normalized progress bars |
| Completed projects incl. failed | `_buildProjectsCard`, color-coded by `validated?` / `status` |
| Navigate back to first view | Standard `AppBar` back button via `Navigator` |
| Flexible/modern layout | `LayoutBuilder` + `ConstrainedBox` for responsive width on phones/tablets |
| Don't create a token per query | `FortyTwoApi._getValidToken()` caches token in `flutter_secure_storage`, reuses until near expiry |
| Credentials in `.env`, git-ignored | `.env` + `flutter_dotenv`, `.gitignore` excludes `.env` |
| **Bonus**: refresh token at expiration | `_getValidToken()` checks expiry and silently re-requests a new token; `_get()` also retries once on `401` |

## Notes

- Uses `client_credentials` grant (app token), which is the standard
  approach for a read-only lookup tool that doesn't need per-user login.
- If you'd rather implement the Authorization Code flow (user login via
  browser redirect), swap `_requestNewToken()` in `api_service.dart` for
  an `authorization_code` exchange and add `url_launcher`/webview-based
  login — the token caching/refresh logic stays the same.
