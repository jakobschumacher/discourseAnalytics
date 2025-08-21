#' Parse Date Input with Multiple Formats
#'
#' @param date_string Character. Date string in various formats
#' @return Date object
#' @export
parse_date_input <- function(date_string) {
  # Handle NULL
  if (is.null(date_string)) {
    return(Sys.Date())
  }
  
  # If already a Date object, return as-is
  if (inherits(date_string, "Date")) {
    return(date_string)
  }
  
  # Handle empty string or NA
  if (is.na(date_string) || (is.character(date_string) && date_string == "")) {
    return(Sys.Date())
  }
  
  # Convert to character if needed
  date_string <- as.character(date_string)
  
  # Various supported formats
  possible_formats <- c("%Y-%m-%d", "%d.%m.%Y", "%d/%m/%Y", "%Y%m%d", "%d-%m-%Y")
  
  for (format in possible_formats) {
    result <- tryCatch(as.Date(date_string, format = format), error = function(e) NULL)
    if (!is.null(result) && !is.na(result)) {
      return(result)
    }
  }
  
  stop(paste("Ungültiges Datumsformat:", date_string, 
             "\nUnterstützte Formate: YYYY-MM-DD, DD.MM.YYYY, DD/MM/YYYY, DD-MM-YYYY"))
}

#' Calculate Date Range Based on Days Back
#'
#' @param days_back Integer. Number of days to go back from today
#' @return List with start_date and end_date
#' @export
get_date_range <- function(days_back) {
  end_date <- Sys.Date()
  start_date <- end_date - days_back
  
  list(
    start_date = start_date,
    end_date = end_date
  )
}

#' Get Current Year Date Range
#'
#' @return List with start_date and end_date for current year
#' @export
get_current_year_range <- function() {
  start_date <- as.Date(paste0(format(Sys.Date(), "%Y"), "-01-01"))
  end_date <- Sys.Date()
  
  list(
    start_date = start_date,
    end_date = end_date
  )
}

#' Get All Discourse Data
#'
#' Convenience function to retrieve all main data types at once
#' @param start_date Date or character. Start date for time-series data
#' @param end_date Date or character. End date for time-series data
#' @param use_cache Logical. Use cached data if available
#' @return List with all data types
#' @export
get_all_discourse_data <- function(start_date = NULL, end_date = NULL, use_cache = TRUE) {
  
  if (is.null(start_date)) start_date <- Sys.Date() - 30
  if (is.null(end_date)) end_date <- Sys.Date()
  
  start_date <- parse_date_input(start_date)
  end_date <- parse_date_input(end_date)
  
  message("Lade alle Discourse-Daten vom ", start_date, " bis ", end_date)
  
  data <- list()
  
  # Posts und Topics
  data$posts <- get_posts_data(use_cache = use_cache)
  
  # Kategorien
  data$categories <- get_categories_data(use_cache = use_cache)
  
  # User
  data$users <- get_users_data(use_cache = use_cache)
  
  # Daily Engaged Users
  data$daily_engaged <- get_daily_engaged_data(
    start_date = start_date, 
    end_date = end_date, 
    use_cache = use_cache
  )
  
  # Page Views
  data$page_views <- get_page_views_data(
    start_date = start_date, 
    end_date = end_date, 
    use_cache = use_cache
  )
  
  # Trending Search
  data$trending_search <- get_trending_search_data(
    start_date = start_date, 
    end_date = end_date, 
    use_cache = use_cache
  )
  
  message("Alle Daten erfolgreich geladen!")
  return(data)
}

#' Check Package Status
#'
#' Provides information about the package setup and cached data
#' @export
check_discourse_status <- function() {
  cat("=== DISCOURSE ANALYTICS STATUS ===\n\n")
  
  # Credentials prüfen
  auth <- get_discourse_auth(silent = TRUE)
  if (is.null(auth)) {
    cat("❌ Credentials: Nicht konfiguriert\n")
    cat("   Führen Sie setup_discourse_auth() aus\n\n")
  } else {
    cat("✅ Credentials: Konfiguriert (.Renviron)\n")
    cat("   Base URL:", auth$base_url, "\n")
    cat("   Username:", auth$api_username, "\n\n")
  }
  
  # Cache Status
  cache_dir <- get_cache_dir()
  cache_files <- list.files(cache_dir, pattern = "\\.rds$")
  
  if (length(cache_files) == 0) {
    cat("📁 Cache: Leer\n\n")
  } else {
    cat("📁 Cache:", length(cache_files), "Dateien\n")
    
    # Cache-Dateien mit Alter anzeigen
    for (file in cache_files) {
      file_path <- file.path(cache_dir, file)
      file_age <- difftime(Sys.time(), file.info(file_path)$mtime, units = "hours")
      cat("   -", gsub("\\.rds$", "", file), "(", round(as.numeric(file_age), 1), "h alt)\n")
    }
    cat("\n")
  }
  
  # Verbindungstest (falls Credentials vorhanden)
  if (!is.null(auth)) {
    cat("🔗 Verbindungstest...\n")
    test_result <- test_discourse_connection(
      auth$base_url, 
      auth$api_key, 
      auth$api_username
    )
    
    if (test_result$success) {
      cat("✅ Verbindung: OK\n\n")
    } else {
      cat("❌ Verbindung: Fehler -", test_result$error, "\n\n")
    }
  }
  
  cat("Führen Sie get_all_discourse_data() aus, um alle Daten zu laden.\n")
}

#' Print Package Help
#'
#' Shows basic usage instructions
#' @export
discourse_help <- function() {
  cat("=== DISCOURSE ANALYTICS PACKAGE ===\n\n")
  cat("ERSTE SCHRITTE:\n")
  cat("1. setup_discourse_auth()           # API-Credentials einrichten\n")
  cat("2. check_discourse_status()         # Status prüfen\n")
  cat("3. get_all_discourse_data()         # Alle Daten laden\n\n")
  
  cat("EINZELNE DATENTYPEN:\n")
  cat("- get_posts_data()                  # Posts und Topics\n")
  cat("- get_categories_data()             # Kategorien\n")
  cat("- get_users_data()                  # User-Daten\n")
  cat("- get_daily_engaged_data()          # Tägliche aktive User\n")
  cat("- get_page_views_data()             # Seitenaufrufe\n")
  cat("- get_trending_search_data()        # Trending Suchbegriffe\n\n")
  
  cat("HILFSFUNKTIONEN:\n")
  cat("- clear_discourse_cache()           # Cache leeren\n")
  cat("- parse_date_input()                # Datum parsen\n")
  cat("- get_date_range(30)                # Letzten 30 Tage\n\n")
  
  cat("BEISPIELE:\n")
  cat('# Daten der letzten 7 Tage:\n')
  cat('data <- get_all_discourse_data(start_date = Sys.Date() - 7)\n\n')
  
  cat('# Spezifischer Zeitraum:\n')
  cat('data <- get_all_discourse_data("2024-01-01", "2024-01-31")\n\n')
  
  cat("Für Details: ?funktionsname (z.B. ?get_posts_data)\n")
}