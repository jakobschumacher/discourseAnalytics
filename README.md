# discourseAnalytics R Package

Ein R-Package zur Analyse von Discourse Forum KPIs über die Discourse API.

## Installation

### Lokale Installation (Entwicklung)

```r
# Falls devtools noch nicht installiert:
install.packages("devtools")

# Package installieren:
devtools::install_local("path/to/discourseAnalytics")
```

### Abhängigkeiten

Das Package benötigt nur wenige Dependencies:
- `httr` (für API-Calls)
- `jsonlite` (für JSON-Parsing)
- `base64enc` (für Credential-Verschlüsselung)

```r
install.packages(c("httr", "jsonlite", "base64enc"))
```

## Erste Schritte

### 1. API-Credentials einrichten

```r
library(discourseAnalytics)

# Interaktive Einrichtung der API-Credentials
setup_discourse_auth()
```

Sie benötigen:
- **Base URL** Ihrer Discourse-Instanz (z.B. `https://forum.example.com/`)
- **API Key** erstellen:
  1. Admin-Panel > Erweitert > API-Schlüssel
  2. Button "API-Schlüssel hinzufügen"
  3. Einstellungen:
     - Beschreibung: "Analytics" 
     - Benutzerrang: Einzelbenutzer
     - Bereich: Nur Lesen
  4. API-Schlüssel kopieren
- **Admin Username**

### 2. Status prüfen

```r
# Überprüfen ob alles konfiguriert ist
check_discourse_status()
```

### 3. Daten laden

```r
# Alle Daten der letzten 30 Tage laden
data <- get_all_discourse_data()

# Spezifischer Zeitraum
data <- get_all_discourse_data(
  start_date = "2024-01-01", 
  end_date = "2024-01-31"
)
```

## Verfügbare Funktionen

### Daten-Abfrage

```r
# Alle Daten auf einmal
data <- get_all_discourse_data()

# Einzelne Datentypen
posts <- get_posts_data()
categories <- get_categories_data()
users <- get_users_data()
engagement <- get_daily_engaged_data()
views <- get_page_views_data()
searches <- get_trending_search_data()
```

### Hilfsfunktionen

```r
# Cache verwalten
clear_discourse_cache()

# Datumsformate parsen
date <- parse_date_input("31.12.2024")  # Unterstützt verschiedene Formate

# Vordefinierte Zeiträume
range <- get_date_range(30)  # Letzten 30 Tage
year_range <- get_current_year_range()  # Aktuelles Jahr

# Hilfe anzeigen
discourse_help()
```

## Caching

Das Package verwendet automatisches Caching um API-Calls zu reduzieren:

- **Posts**: 6 Stunden
- **Categories**: 24 Stunden  
- **Users**: 12 Stunden
- **Time-series Daten**: 6 Stunden

```r
# Cache deaktivieren
data <- get_posts_data(use_cache = FALSE)

# Cache leeren
clear_discourse_cache()
```

## Fehlerbehandlung

Das Package hat eingebaute Fehlerbehandlung:

- **Retry-Mechanismus** bei temporären API-Fehlern
- **Rate Limiting** Respektierung
- **Verbindungstest** bei Setup
- **Informative Fehlermeldungen**

## Sicherheit

- Credentials werden verschlüsselt in `~/.discourseAnalytics/` gespeichert
- Dateiberechtigungen auf User-only gesetzt (Unix/Linux)
- API-Keys werden nie im Klartext in R-Objekten gespeichert

## Beispiele

### Basis-Analyse

```r
library(discourseAnalytics)

# Setup (einmalig)
setup_discourse_auth()

# Daten laden
data <- get_all_discourse_data(start_date = Sys.Date() - 90)

# Basis-Statistiken
summary(data$posts)
nrow(data$users)
table(data$categories$name)
```

### Erweiterte Analyse

```r
# Posts pro Monat
library(dplyr)

posts_monthly <- data$posts %>%
  mutate(month = format(created_at, "%Y-%m")) %>%
  group_by(month) %>%
  summarise(
    topics = n(),
    total_posts = sum(posts_count),
    total_views = sum(views),
    avg_engagement = mean(like_count)
  )

# Aktive User in den letzten 30 Tagen
recent_users <- data$users %>%
  filter(last_seen_at > Sys.Date() - 30) %>%
  nrow()

# Top Kategorien nach Aktivität
top_categories <- data$categories %>%
  arrange(desc(post_count)) %>%
  head(10)
```

## Troubleshooting

### Häufige Probleme

**1. "Keine Credentials gefunden"**
```r
# Lösung: Setup ausführen
setup_discourse_auth()
```

**2. "API Fehler: HTTP 403"**
```r
# Lösung: API-Key und Berechtigungen prüfen
check_discourse_status()
```

**3. "Rate limit erreicht"**
```r
# Lösung: Warten oder Cache verwenden
clear_discourse_cache()  # Falls alte Daten OK sind
```

**4. Cache-Probleme**
```r
# Cache komplett leeren
clear_discourse_cache()

# Ohne Cache laden
data <- get_all_discourse_data(use_cache = FALSE)
```

### Debug-Informationen

```r
# Vollständiger Status-Check
check_discourse_status()

# Einzelne Verbindung testen
library(httr)
auth <- get_discourse_auth()
response <- GET(paste0(auth$base_url, "/categories.json"),
                add_headers("Api-Key" = auth$api_key, 
                           "Api-Username" = auth$api_username))
status_code(response)
```

## Für Entwickler

### Package Structure

```
discourseAnalytics/
├── R/
│   ├── auth.R           # Authentifizierung
│   ├── api_core.R       # Core API-Funktionen
│   ├── data_functions.R # Daten-Abfrage-Funktionen
│   └── utils.R          # Hilfsfunktionen
├── man/                 # Dokumentation
├── DESCRIPTION          # Package-Metadaten
└── NAMESPACE           # Exports
```

### Tests hinzufügen

```r
# Testinfrastruktur
usethis::use_testthat()

# Beispiel-Test
test_that("date parsing works", {
  expect_equal(parse_date_input("2024-01-01"), as.Date("2024-01-01"))
  expect_equal(parse_date_input("01.01.2024"), as.Date("2024-01-01"))
})
```

## Support

Bei Problemen oder Fragen:

1. Status prüfen: `check_discourse_status()`
2. Hilfe anzeigen: `discourse_help()`
3. Cache leeren: `clear_discourse_cache()`
4. Setup wiederholen: `setup_discourse_auth(force_setup = TRUE)`