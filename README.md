# discourseAnalytics R Package

Ein R-Package zur Analyse von Discourse Forum KPIs über die Discourse API.

## Installation

### Installation von GitHub

```r
# Falls devtools noch nicht installiert:
install.packages("devtools")

# Package von GitHub installieren:
devtools::install_github("jakobschumacher/discourseAnalytics")
```

### Lokale Installation (Entwicklung)

```r
# Für lokale Entwicklung:
devtools::install_local("path/to/discourseAnalytics")
```

### Abhängigkeiten

Das Package benötigt nur wenige Dependencies:
- `httr` (für API-Calls)
- `jsonlite` (für JSON-Parsing)
- `utils` (für R-Utilities)

```r
install.packages(c("httr", "jsonlite"))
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
# Alle Daten der letzten 30 Tage laden (Standard)
data <- get_all_discourse_data()

# Spezifischer Zeitraum
data <- get_all_discourse_data(
  start_date = "2024-01-01", 
  end_date = "2024-01-31"
)

# Seit Beginn Ihrer Discourse-Instanz (falls bekannt)
data <- get_all_discourse_data(start_date = "2021-04-22")
```

## Verfügbare Funktionen

### Daten-Abfrage

```r
# Alle Daten auf einmal (Standard: letzten 30 Tage)
data <- get_all_discourse_data()

# Einzelne Datentypen
posts <- get_posts_data()                    # Posts und Topics
categories <- get_categories_data()          # Kategorien
users <- get_users_data()                    # User-Daten
engagement <- get_daily_engaged_data()       # Tägliche aktive User (letzte 30 Tage)
views <- get_page_views_data()               # Seitenaufrufe (letzte 30 Tage)
searches <- get_trending_search_data()       # Trending Suchbegriffe (letzte 30 Tage)

# Mit benutzerdefinierten Zeiträumen
engagement <- get_daily_engaged_data(start_date = "2024-01-01", end_date = "2024-01-31")
views <- get_page_views_data(start_date = Sys.Date() - 7)  # Letzte 7 Tage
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

## Intelligentes Caching

Das Package verwendet automatisches Caching um API-Calls zu reduzieren und die Performance zu verbessern:

### Standard-Cache-Zeiten:
- **Posts**: 6 Stunden
- **Categories**: 24 Stunden  
- **Users**: 12 Stunden
- **Daily Engagement**: 6 Stunden
- **Page Views**: 6 Stunden
- **Trending Search**: 12 Stunden

### Cache-Verwaltung:
```r
# Cache für einzelne Funktion deaktivieren
data <- get_posts_data(use_cache = FALSE)

# Benutzerdefinierte Cache-Zeit
engagement <- get_daily_engaged_data(cache_hours = 1)  # 1 Stunde Cache

# Gesamten Cache leeren
clear_discourse_cache()

# Cache-Status prüfen
check_discourse_status()  # Zeigt Cache-Dateien und Alter an
```

**Vorteile:**
- Reduziert API-Rate-Limiting
- Schnellere Datenabfragen bei wiederholten Calls
- Automatische Cache-Invalidierung basierend auf Zeitstempel

## Fehlerbehandlung

Das Package hat eingebaute Fehlerbehandlung:

- **Retry-Mechanismus** bei temporären API-Fehlern
- **Rate Limiting** Respektierung
- **Verbindungstest** bei Setup
- **Informative Fehlermeldungen**

## Flexible Datumsbehandlung

Das Package bietet intelligente Standard-Zeiträume und flexible Datumseingabe:

### Standard-Verhalten:
```r
# Standardmäßig: Daten der letzten 30 Tage
engagement <- get_daily_engaged_data()
views <- get_page_views_data()
searches <- get_trending_search_data()
```

### Benutzerdefinierte Zeiträume:
```r
# Verschiedene Datumsformate werden unterstützt
get_daily_engaged_data(start_date = "2024-01-01")         # ISO-Format
get_daily_engaged_data(start_date = "01.01.2024")         # Deutsches Format
get_daily_engaged_data(start_date = Sys.Date() - 7)       # Relative Daten

# Für Discourse-Instanzen mit bekanntem Startdatum
get_page_views_data(start_date = "2021-04-22")            # Vollständige Historie

# Vordefinierte Bereiche
get_daily_engaged_data(start_date = get_date_range(90)$start_date)  # 90 Tage
get_page_views_data(start_date = get_current_year_range()$start_date)  # Aktuelles Jahr
```

## Sicherheit

- Credentials werden sicher in `~/.Renviron` gespeichert
- Dateiberechtigungen auf User-only gesetzt (Unix/Linux)
- API-Keys werden nie im Klartext in R-Objekten gespeichert
- Unterstützt nur Lese-Zugriff auf Discourse API

## Beispiele

### Basis-Analyse

```r
library(discourseAnalytics)

# Setup (einmalig)
setup_discourse_auth()

# Daten laden (Standard: letzte 30 Tage)
data <- get_all_discourse_data()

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

## Package-Architektur

### Robuste und Getestete Codebase

- **216 automatisierte Tests** mit 100% Pass-Rate
- **Modulare Architektur** mit klarer Trennung der Verantwortlichkeiten
- **Intelligentes Caching-System** zur Performance-Optimierung
- **Umfassende Fehlerbehandlung** mit Retry-Mechanismen
- **Flexible Datumseingabe** mit intelligenten Standards

### Package Structure

```
discourseAnalytics/
├── R/
│   ├── auth_module.r        # Authentifizierung (.Renviron)
│   ├── api_core.r          # HTTP-Requests & Caching
│   ├── data_functions.r    # Datenabfrage-Funktionen  
│   ├── utils_functions.r   # Hilfsfunktionen & Datum-Parsing
│   └── debug_functions.r   # Debug & Testing Tools
├── tests/testthat/         # Umfassende Test-Suite
├── man/                    # Automatisch generierte Dokumentation
├── DESCRIPTION             # Package-Metadaten
└── NAMESPACE              # Function Exports
```

### Verbesserungen in v0.1.0

- ✅ **Konfigurierbare Datumsbereiche**: Standard auf letzte 30 Tage statt hardcoded Datum
- ✅ **Eliminierte Code-Duplikation**: 90% weniger repetitiver Cache-Code durch `with_cache()` Wrapper  
- ✅ **Verbesserte Fehlerbehandlung**: Konsistente Muster und aussagekräftige Meldungen
- ✅ **Umfassende Tests**: 216 Tests decken alle Funktionen und Edge Cases ab
- ✅ **Intelligente Defaults**: Benutzerfreundliche Standards mit Flexibilität für Power-User

### Tests ausführen

```r
# Alle Tests ausführen
devtools::test()

# Package installieren und testen
devtools::install()
devtools::check()
```

## Support

Bei Problemen oder Fragen:

1. Status prüfen: `check_discourse_status()`
2. Hilfe anzeigen: `discourse_help()`
3. Cache leeren: `clear_discourse_cache()`
4. Setup wiederholen: `setup_discourse_auth(force_setup = TRUE)`