#' Setup Discourse Authentication via .Renviron
#'
#' Interactive setup of Discourse API credentials. Stores credentials in .Renviron file
#' for secure and persistent access across R sessions.
#'
#' @param base_url Character. The base URL of your Discourse instance (e.g., "https://forum.example.com/")
#' @param api_key Character. Your Discourse API key (optional, will prompt if not provided)
#' @param api_username Character. Your Discourse API username (optional, will prompt if not provided)
#' @param global Logical. If TRUE, uses global .Renviron (~/.Renviron), if FALSE uses project .Renviron
#' @param force_setup Logical. Force re-setup even if credentials exist
#' @return Invisible list with authentication details
#' @export
#' @examples
#' \dontrun{
#' setup_discourse_auth("https://forum.example.com/")
#' }
setup_discourse_auth <- function(base_url = NULL, api_key = NULL, api_username = NULL, 
                                 global = TRUE, force_setup = FALSE) {
  
  # Bestehende Credentials prüfen
  existing_auth <- get_discourse_auth(silent = TRUE)
  if (!is.null(existing_auth) && !force_setup) {
    message("Credentials bereits vorhanden in .Renviron")
    message("Base URL: ", existing_auth$base_url)
    message("Username: ", existing_auth$api_username)
    message("\nVerwende setup_discourse_auth(force_setup = TRUE) zum Überschreiben.")
    return(invisible(existing_auth))
  }
  
  cat("=== DISCOURSE API SETUP ===\n")
  cat("Credentials werden in .Renviron gespeichert.\n")
  cat("Sie benötigen Admin-Zugang zu Ihrer Discourse-Instanz.\n\n")
  cat("API Key erstellen:\n")
  cat("1. Admin-Panel -> Erweitert -> API-Schlüssel\n")
  cat("2. Button 'API-Schlüssel hinzufügen'\n")
  cat("3. Einstellungen:\n")
  cat("   - Beschreibung: 'Agora Analytics'\n")
  cat("   - Benutzerrang: Einzelbenutzer\n")
  cat("   - Bereich: Nur Lesen\n")
  cat("5. API-Schlüssel kopieren\n")
  cat("   WICHTIG: Der API-Schlüssel benötigt nur LESE-Rechte!\n\n")
  
  # Base URL abfragen
  if (is.null(base_url)) {
    base_url <- readline("Discourse Base URL (z.B. https://forum.example.com/): ")
  }
  
  # Trailing slash entfernen falls vorhanden
  base_url <- sub("/$", "", base_url)
  
  # API Key abfragen
  if (is.null(api_key)) {
    api_key <- readline("API Key: ")
  }
  
  # Username abfragen
  if (is.null(api_username)) {
    api_username <- readline("API Username (Admin-Username): ")
  }
  
  # Credentials testen
  cat("\nTeste Verbindung...\n")
  test_result <- test_discourse_connection(base_url, api_key, api_username)
  
  if (!test_result$success) {
    stop("Verbindungstest fehlgeschlagen: ", test_result$error)
  }
  
  cat("✓ Verbindung erfolgreich!\n")
  
  # .Renviron Pfad bestimmen
  if (global) {
    renviron_path <- file.path(Sys.getenv("HOME"), ".Renviron")
  } else {
    renviron_path <- ".Renviron"
  }
  
  # Bestehende .Renviron lesen (falls vorhanden)
  existing_lines <- character(0)
  if (file.exists(renviron_path)) {
    existing_lines <- readLines(renviron_path, warn = FALSE)
    # Bestehende Discourse-Variablen entfernen
    existing_lines <- existing_lines[!grepl("^DISCOURSE_", existing_lines)]
  }
  
  # Neue Credentials hinzufügen
  new_lines <- c(
    existing_lines,
    "",
    "# Discourse Analytics Credentials",
    paste0("DISCOURSE_BASE_URL=", base_url),
    paste0("DISCOURSE_API_KEY=", api_key),
    paste0("DISCOURSE_API_USERNAME=", api_username)
  )
  
  # In .Renviron schreiben
  writeLines(new_lines, renviron_path)
  
  cat("✓ Credentials gespeichert in:", renviron_path, "\n")
  cat("✓ Starten Sie R neu, damit die Umgebungsvariablen geladen werden.\n")
  
  # Für aktuellen Session auch setzen
  Sys.setenv(
    DISCOURSE_BASE_URL = base_url,
    DISCOURSE_API_KEY = api_key,
    DISCOURSE_API_USERNAME = api_username
  )
  
  invisible(list(
    base_url = base_url,
    api_key = api_key,
    api_username = api_username
  ))
}

#' Get Discourse Authentication from Environment Variables
#'
#' @param silent Logical. If TRUE, doesn't show error messages for missing credentials
#' @return List with authentication details or NULL if not found
#' @export
get_discourse_auth <- function(silent = FALSE) {
  
  base_url <- Sys.getenv("DISCOURSE_BASE_URL")
  api_key <- Sys.getenv("DISCOURSE_API_KEY")
  api_username <- Sys.getenv("DISCOURSE_API_USERNAME")
  
  # Prüfen ob alle Variablen gesetzt sind
  if (base_url == "" || api_key == "" || api_username == "") {
    if (!silent) {
      stop("Discourse Credentials nicht gefunden in Umgebungsvariablen.\n", 
           "Führen Sie setup_discourse_auth() aus oder setzen Sie:\n",
           "- DISCOURSE_BASE_URL\n",
           "- DISCOURSE_API_KEY\n", 
           "- DISCOURSE_API_USERNAME")
    }
    return(NULL)
  }
  
  return(list(
    base_url = base_url,
    api_key = api_key,
    api_username = api_username
  ))
}

#' Test Discourse Connection
#'
#' @param base_url Character. Base URL
#' @param api_key Character. API key
#' @param api_username Character. API username
#' @return List with success status and error message if applicable
test_discourse_connection <- function(base_url, api_key, api_username) {
  tryCatch({
    response <- httr::GET(
      url = paste0(base_url, "/categories.json"),
      httr::add_headers(
        "Api-Key" = api_key,
        "Api-Username" = api_username
      ),
      httr::timeout(10)
    )
    
    if (httr::status_code(response) == 200) {
      return(list(success = TRUE))
    } else {
      return(list(success = FALSE, error = paste("HTTP", httr::status_code(response))))
    }
  }, error = function(e) {
    return(list(success = FALSE, error = e$message))
  })
}

#' Check if Discourse Credentials are Available
#'
#' @return Logical. TRUE if all required credentials are set
#' @export
has_discourse_credentials <- function() {
  auth <- get_discourse_auth(silent = TRUE)
  return(!is.null(auth))
}

#' Remove Discourse Credentials from .Renviron
#'
#' @param global Logical. If TRUE, removes from global .Renviron, if FALSE from project .Renviron
#' @export
remove_discourse_credentials <- function(global = TRUE) {
  
  # .Renviron Pfad bestimmen
  if (global) {
    renviron_path <- file.path(Sys.getenv("HOME"), ".Renviron")
  } else {
    renviron_path <- ".Renviron"
  }
  
  if (!file.exists(renviron_path)) {
    message("Keine .Renviron Datei gefunden")
    return(invisible(FALSE))
  }
  
  # Bestehende .Renviron lesen
  existing_lines <- readLines(renviron_path, warn = FALSE)
  
  # Discourse-Variablen entfernen (und Kommentar)
  filtered_lines <- existing_lines[!grepl("^DISCOURSE_|^# Discourse Analytics", existing_lines)]
  
  # Zurückschreiben
  writeLines(filtered_lines, renviron_path)
  
  # Aus aktueller Session entfernen
  Sys.unsetenv(c("DISCOURSE_BASE_URL", "DISCOURSE_API_KEY", "DISCOURSE_API_USERNAME"))
  
  message("Discourse Credentials aus .Renviron entfernt")
  message("Starten Sie R neu, um die Änderungen zu übernehmen")
  
  invisible(TRUE)
}