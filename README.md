# Smart PFE

A bilingual (Arabic/English), responsive Flutter Web prototype for graduation-project management and supervisor allocation at Kasdi Merbah University, Ouargla.

## Included workflows

- Student: browse approved topics, submit and track supervision requests, manage the group workspace, and view defense information.
- Teacher: review incoming requests, manage proposed topics, supervise assigned groups, and update progress.
- Administration: manage academic phases, approve topics, assign delegated groups, run allocation strategies, and schedule defenses.
- Interface: Arabic RTL and English LTR, light/dark themes, responsive navigation.

## Run locally

```bash
flutter pub get
flutter run -d chrome
```

## Verify before deployment

```bash
flutter analyze
flutter test
flutter build web --release
```

## Demo access

The current version is a front-end prototype backed by in-memory sample data. It does not yet connect to a production database or real university authentication service. Changes are reset when the app is restarted; file upload/download flows are simulated.

All demo accounts use the password `demo1234`.

- Student: `amina.benali@univ-ouargla.dz`
- Teacher: `karim.haddad@univ-ouargla.dz`
- Administration: `admin@univ-ouargla.dz`

## Netlify

The repository includes `netlify.toml`. Netlify builds the Flutter Web release into `build/web` and applies a single-page-app fallback for client-side routes. The build uses Flutter 3.50.3 to match the project SDK metadata.
