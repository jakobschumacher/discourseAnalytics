#' Core API Request Function
#'
#' @param endpoint Character. API endpoint (without base URL)
#' @param auth List. Authentication details (from get_discourse_auth())
#' @param max_retries Integer. Maximum number of retry attempts
#' @param retry_delay Numeric. Delay between retries in seconds
#' @return Parsed JSON response
discourse_api_request <- function(endpoint, auth = NULL, max_retries = 3, retry_delay = 1) {
  
  if (is.null(auth)) {
    auth <- get_discourse_auth()
  }
  
  url <- paste0(auth$base_url, "/", gsub("^/", "", endpoint))
  
  for (attempt in 1:max_retries) {
    tryCatch({
      response <- httr::GET(
        url = url,
        httr::add_headers(
          "Api-Key" = auth$api_key,
          "Api-Username" = auth$api_username,
          "User-Agent" = "discourseAnalytics R Package"
        ),
        httr::timeout(30)
      )
      
      # Rate limiting respektieren
      if (httr::status_code(response) == 429) {
        if (attempt < max_retries) {
          warning("Rate limit erreicht, warte ", retry_delay * attempt, " Sekunden...")
          Sys.sleep(retry_delay * attempt)
          next
        } else {
          stop("Rate limit erreicht - versuchen Sie es später erneut")
        }
      }
      
      # Andere HTTP Fehler
      if (httr::status_code(response) != 200) {
        stop("API Fehler: HTTP ", httr::status_code(response))
      }
      
      # JSON parsen
      content <- httr::content(response, as = "text", encoding = "UTF-8")
      return(jsonlite::fromJSON(content))
      
    }, error = function(e) {
      if (attempt == max_retries) {
        stop("API Request fehlgeschlagen nach ", max_retries, " Versuchen: ", e$message)
      } else {
        warning("Versuch ", attempt, " fehlgeschlagen: ", e$message, " - Wiederhole...")
        Sys.sleep(retry_delay)
      }
    })
  }
}

#' Check Cache Validity
#'
#' @param cache_file Character. Path to cache file
#' @param max_age_hours Numeric. Maximum age in hours
#' @return Logical. TRUE if cache is valid
is_cache_valid <- function(cache_file, max_age_hours = 24) {
  if (!file.exists(cache_file)) {
    return(FALSE)
  }
  
  file_age <- difftime(Sys.time(), file.info(cache_file)$mtime, units = "hours")
  return(as.numeric(file_age) < max_age_hours)
}

#' Get Cache Directory
#'
#' @return Character. Path to cache directory
get_cache_dir <- function() {
  cache_dir <- file.path(Sys.getenv("HOME"), ".discourseAnalytics", "cache")
  
  if (!dir.exists(cache_dir)) {
    dir.create(cache_dir, recursive = TRUE)
  }
  
  return(cache_dir)
}

#' Save Data to Cache
#'
#' @param data Any R object to cache
#' @param cache_key Character. Unique key for this data
save_to_cache <- function(data, cache_key) {
  cache_file <- file.path(get_cache_dir(), paste0(cache_key, ".rds"))
  
  tryCatch({
    saveRDS(data, cache_file)
  }, error = function(e) {
    warning("Cache speichern fehlgeschlagen: ", e$message)
  })
}

#' Load Data from Cache
#'
#' @param cache_key Character. Cache key
#' @param max_age_hours Numeric. Maximum age in hours
#' @return Cached data or NULL if not valid
load_from_cache <- function(cache_key, max_age_hours = 24) {
  cache_file <- file.path(get_cache_dir(), paste0(cache_key, ".rds"))
  
  if (!is_cache_valid(cache_file, max_age_hours)) {
    return(NULL)
  }
  
  tryCatch({
    return(readRDS(cache_file))
  }, error = function(e) {
    warning("Cache laden fehlgeschlagen: ", e$message)
    return(NULL)
  })
}

#' Generic Cached Data Fetcher
#'
#' @param cache_key Character. Unique cache identifier
#' @param cache_hours Numeric. Cache validity in hours
#' @param use_cache Logical. Whether to use caching
#' @param data_fetcher Function. Function that fetches fresh data when cache is invalid
#' @param data_type Character. Description of data type for messages
#' @return Data returned by data_fetcher function
with_cache <- function(cache_key, cache_hours, use_cache, data_fetcher, data_type = "Daten") {
  # Check cache first
  if (use_cache) {
    cached_data <- load_from_cache(cache_key, cache_hours)
    if (!is.null(cached_data)) {
      message("Verwende gecachte ", data_type)
      return(cached_data)
    }
  }
  
  # Fetch fresh data
  message("Lade ", data_type, " von API...")
  data <- data_fetcher()
  
  # Save to cache
  if (use_cache) {
    save_to_cache(data, cache_key)
  }
  
  return(data)
}

#' Clear All Cache
#'
#' @export
clear_discourse_cache <- function() {
  cache_dir <- get_cache_dir()
  cache_files <- list.files(cache_dir, pattern = "\\.rds$", full.names = TRUE)
  
  if (length(cache_files) > 0) {
    file.remove(cache_files)
    message("Cache geleert: ", length(cache_files), " Dateien entfernt")
  } else {
    message("Cache ist bereits leer")
  }
}