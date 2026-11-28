# 🌍 Country Explorer

A Flutter app for exploring every country in the world, built for the **HNG Internship – Mobile Stage Two** task.
Data comes live from the [REST Countries API](https://restcountries.com).

## ▶️ Try it online (no install needed)

**[Open Country Explorer on Appetize.io](https://appetize.io/app/b_nfs4hefvzgd6uq4u3x44pmvaz4)**

Runs in your browser on a virtual phone. Nothing to download.

---

## ✨ Features

### Explore
- All **254 countries and territories**, grouped **A–Z** with sticky letter headers
- **Search** by country name or capital city
- **Quick continent chips**: tap Africa, Asia, Europe… for one-tap filtering
- **Advanced filters** (bottom sheet): **continent**, **language** (searchable) and **time zone**, with a live "Show N countries" count
- **Sort** by name, population or area
- **List or grid view**
- **🎲 Surprise me**: opens a random country
- Pull to refresh, loading placeholders, friendly error and empty states

### Country details
- Large flag header with a smooth hero animation
- Short description with **Read more**
- Stat cards: **population, area, population density, time zones**
- Capital, region, government type, demonym
- Languages, currencies, calling code, internet domain, driving side, ISO codes
- **Neighbouring countries**: tap to jump to them
- Copy a country summary to the clipboard

### More
- **Favourites**: save countries with the ♥ button, kept between launches
- **Light, dark or system theme**, remembered between launches
- **Works offline**: country data is cached on the device and refreshed daily
- Custom app icon and Material 3 design

---

## 🛠 Tech

| | |
|---|---|
| Framework | Flutter (Material 3) |
| State | `provider` |
| Data | REST Countries API v5 (`http`) |
| Storage | `shared_preferences` (favourites, theme, offline cache) |
| Images | `cached_network_image` |

```
lib/
├── main.dart                   # App, theme, bottom navigation
├── theme.dart                  # Colours and light/dark themes
├── api_service.dart            # REST Countries v5 client (paging, errors)
├── country.dart                # Country model
├── countries_provider.dart     # Loading + offline cache
├── favorites_provider.dart     # Saved countries
├── theme_provider.dart         # Theme mode
├── home_screen.dart            # Explore tab
├── filter_screen.dart          # Filter sheet
├── country_details_screen.dart # Details page
├── favorites_screen.dart       # Favourites tab
├── settings_screen.dart        # Settings tab
├── widgets.dart                # Shared widgets
└── format.dart                 # Number formatting
```

---

## 🚀 Run it yourself

### 1. Clone the repository
```sh
git clone https://github.com/oyeniyi66/Country-Explorer.git
cd Country-Explorer
```

### 2. Get a REST Countries API key
The app uses the [REST Countries v5 API](https://restcountries.com), which needs a free API key.
Sign up at https://restcountries.com/sign-up and copy your key.

### 3. Run the app with your key
The key is passed in at build time, so it is never committed to the repository:
```sh
flutter pub get
flutter run --dart-define=RC_API_KEY=your_key_here
```

Build an APK (for a phone or Appetize.io):
```sh
flutter build apk --release --dart-define=RC_API_KEY=your_key_here
```
The APK is created at `build/app/outputs/flutter-apk/app-release.apk`.

### Run the tests
```sh
flutter test
```

---

## 👤 Author
**Oyeniyi**: [GitHub](https://github.com/oyeniyi66)
