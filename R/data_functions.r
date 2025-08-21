#' Get Posts and Topics Data
#'
#' @param key Character. Discourse endpoint key (default: "latest")
#' @param number_of_pages Integer. Number of pages to query (default: 28)
#' @param use_cache Logical. Use cached data if available (default: TRUE)
#' @param cache_hours Numeric. Cache validity in hours (default: 6)
#' @return data.frame with posts data
#' @export
get_posts_data <- function(key = "latest", number_of_pages = 28, use_cache = TRUE, cache_hours = 6) {
  
  cache_key <- paste0("posts_", key, "_", number_of_pages)
  
  # Use the generic caching wrapper
  with_cache(
    cache_key = cache_key,
    cache_hours = cache_hours, 
    use_cache = use_cache,
    data_type = "Posts-Daten",
    data_fetcher = function() {
      all_data <- list()
      
      for (i in 0:number_of_pages) {
        if (i %% 5 == 0) {
          message("Seite ", i, " von ", number_of_pages)
        }
        
        endpoint <- paste0(key, ".json?page=", i)
        response_data <- discourse_api_request(endpoint)
        
        if (!is.null(response_data$topic_list$topics)) {
          topics <- response_data$topic_list$topics
          
          # Nur relevante Spalten auswählen
          required_cols <- c("title", "created_at", "posts_count", "views", "like_count", "category_id")
          available_cols <- intersect(required_cols, names(topics))
          
          if (length(available_cols) > 0 && nrow(topics) > 0) {
            topic_subset <- topics[, available_cols, drop = FALSE]
            all_data[[length(all_data) + 1]] <- topic_subset
          }
        }
      }
      
      # Alle data.frames zusammenfügen
      if (length(all_data) == 0) {
        stop("Keine Posts-Daten gefunden")
      }
      
      data <- do.call(rbind, all_data)
      
      # Fehlende Spalten mit Standardwerten hinzufügen
      required_cols <- c("title", "created_at", "posts_count", "views", "like_count", "category_id")
      for (col in required_cols) {
        if (!col %in% names(data)) {
          if (col %in% c("posts_count", "views", "like_count", "category_id")) {
            data[[col]] <- 0
          } else {
            data[[col]] <- ""
          }
        }
      }
      
      # Datum konvertieren
      data$created_at <- as.POSIXct(data$created_at, format = "%Y-%m-%dT%H:%M:%S", tz = "UTC")
      
      message("Posts-Daten geladen: ", nrow(data), " Einträge")
      return(data)
    }
  )
}

#' Get Categories Data
#'
#' @param use_cache Logical. Use cached data if available (default: TRUE)
#' @param cache_hours Numeric. Cache validity in hours (default: 24)
#' @return data.frame with categories data
#' @export
get_categories_data <- function(use_cache = TRUE, cache_hours = 24) {
  
  cache_key <- "categories"
  
  # Use the generic caching wrapper
  with_cache(
    cache_key = cache_key,
    cache_hours = cache_hours,
    use_cache = use_cache,
    data_type = "Kategorien-Daten",
    data_fetcher = function() {
      response_data <- discourse_api_request("categories.json")
      categories_data <- response_data$category_list$categories
      
      # Prüfen ob es bereits ein data.frame ist
      if (is.data.frame(categories_data)) {
        # Bereits ein data.frame - nur relevante Spalten auswählen
        required_cols <- c("id", "name", "topic_count", "post_count", "color")
        available_cols <- intersect(required_cols, names(categories_data))
        
        data <- categories_data[, available_cols, drop = FALSE]
        
        # Fehlende Spalten mit Standardwerten hinzufügen
        for (col in required_cols) {
          if (!col %in% names(data)) {
            if (col %in% c("id", "topic_count", "post_count")) {
              data[[col]] <- 0
            } else {
              data[[col]] <- ""
            }
          }
        }
        
        # Spalten in richtige Reihenfolge bringen
        data <- data[, required_cols, drop = FALSE]
        
      } else {
        # Fallback: Manuelle Konvertierung (falls doch Liste)
        message("Unerwartete Datenstruktur - verwende Fallback-Parsing")
        
        data <- data.frame(
          id = integer(0),
          name = character(0),
          topic_count = integer(0),
          post_count = integer(0),
          color = character(0),
          stringsAsFactors = FALSE
        )
        
        for (i in 1:length(categories_data)) {
          category <- categories_data[[i]]
          if (is.list(category)) {
            data <- rbind(data, data.frame(
              id = category$id %||% 0,
              name = category$name %||% "",
              topic_count = category$topic_count %||% 0,
              post_count = category$post_count %||% 0,
              color = category$color %||% "",
              stringsAsFactors = FALSE
            ))
          }
        }
      }
      
      message("Kategorien-Daten geladen: ", nrow(data), " Kategorien")
      return(data)
    }
  )
}

#' Get Active Users Data
#'
#' @param number_of_pages Integer. Number of pages to query (default: 29)
#' @param use_cache Logical. Use cached data if available (default: TRUE)
#' @param cache_hours Numeric. Cache validity in hours (default: 12)
#' @return data.frame with user data
#' @export
get_users_data <- function(number_of_pages = 29, use_cache = TRUE, cache_hours = 12) {
  
  cache_key <- paste0("users_", number_of_pages)
  
  # Cache prüfen
  if (use_cache) {
    cached_data <- load_from_cache(cache_key, cache_hours)
    if (!is.null(cached_data)) {
      message("Verwende gecachte User-Daten")
      return(cached_data)
    }
  }
  
  message("Lade User-Daten von API...")
  
  all_users <- list()
  
  for (i in 0:number_of_pages) {
    if (i %% 10 == 0) {
      message("Seite ", i, " von ", number_of_pages)
    }
    
    endpoint <- paste0("admin/users/list/active.json?page=", i)
    response_data <- discourse_api_request(endpoint)
    
    # Response ist direkt ein data.frame, nicht eine Liste von Listen
    if (is.data.frame(response_data) && nrow(response_data) > 0) {
      # Relevante Spalten auswählen
      required_cols <- c("id", "last_seen_at", "created_at", "time_read", "days_visited", "posts_read_count", "post_count")
      available_cols <- intersect(required_cols, names(response_data))
      
      if (length(available_cols) > 0) {
        user_subset <- response_data[, available_cols, drop = FALSE]
        all_users[[length(all_users) + 1]] <- user_subset
      }
    } else if (length(response_data) > 0) {
      # Fallback für Liste-Format (sollte nicht mehr vorkommen)
      message("Unerwartetes Format - verwende Fallback")
      user_df <- data.frame(
        id = integer(0),
        last_seen_at = character(0),
        created_at = character(0),
        time_read = integer(0),
        days_visited = integer(0),
        posts_read_count = integer(0),
        post_count = integer(0),
        stringsAsFactors = FALSE
      )
      
      for (j in 1:length(response_data)) {
        user <- response_data[[j]]
        if (is.list(user)) {
          user_df <- rbind(user_df, data.frame(
            id = user$id %||% 0,
            last_seen_at = user$last_seen_at %||% "",
            created_at = user$created_at %||% "",
            time_read = user$time_read %||% 0,
            days_visited = user$days_visited %||% 0,
            posts_read_count = user$posts_read_count %||% 0,
            post_count = user$post_count %||% 0,
            stringsAsFactors = FALSE
          ))
        }
      }
      
      if (nrow(user_df) > 0) {
        all_users[[length(all_users) + 1]] <- user_df
      }
    }
  }
  
  # Alle data.frames zusammenfügen
  if (length(all_users) == 0) {
    stop("Keine User-Daten gefunden")
  }
  
  data <- do.call(rbind, all_users)
  
  # Fehlende Spalten mit Standardwerten hinzufügen
  required_cols <- c("id", "last_seen_at", "created_at", "time_read", "days_visited", "posts_read_count", "post_count")
  for (col in required_cols) {
    if (!col %in% names(data)) {
      if (col %in% c("id", "time_read", "days_visited", "posts_read_count", "post_count")) {
        data[[col]] <- 0
      } else {
        data[[col]] <- ""
      }
    }
  }
  
  # Datum konvertieren
  data$last_seen_at <- as.POSIXct(data$last_seen_at, format = "%Y-%m-%dT%H:%M:%S", tz = "UTC")
  data$created_at <- as.POSIXct(data$created_at, format = "%Y-%m-%dT%H:%M:%S", tz = "UTC")
  
  # Cache speichern
  if (use_cache) {
    save_to_cache(data, cache_key)
  }
  
  message("User-Daten geladen: ", nrow(data), " User")
  return(data)
}

#' Get Daily Engaged Users Data
#'
#' @param start_date Date or character. Start date (default: 30 days ago, or specify "2021-04-22" for your instance start)
#' @param end_date Date or character. End date (default: today)
#' @param use_cache Logical. Use cached data if available (default: TRUE)
#' @param cache_hours Numeric. Cache validity in hours (default: 6)
#' @return data.frame with daily engagement data
#' @export
get_daily_engaged_data <- function(start_date = NULL, end_date = Sys.Date(), 
                                   use_cache = TRUE, cache_hours = 6) {
  
  # Set default start_date to 30 days ago if not provided
  if (is.null(start_date)) {
    start_date <- Sys.Date() - 30
  }
  
  cache_key <- paste0("daily_engaged_", start_date, "_", end_date)
  
  # Use the generic caching wrapper
  with_cache(
    cache_key = cache_key,
    cache_hours = cache_hours,
    use_cache = use_cache,
    data_type = "Daily-Engaged-Daten",
    data_fetcher = function() {
      endpoint <- paste0("admin/reports/daily_engaged_users.json?end_date=", end_date, "&start_date=", start_date)
      response_data <- discourse_api_request(endpoint)
      
      data <- data.frame(
        day = character(0),
        engaged_users = integer(0),
        stringsAsFactors = FALSE
      )
      
      report_data <- response_data$report$data
      
      for (j in 1:length(report_data)) {
        entry <- report_data[[j]]
        data <- rbind(data, data.frame(
          day = entry$x %||% "",
          engaged_users = entry$y %||% 0,
          stringsAsFactors = FALSE
        ))
      }
      
      # Datum konvertieren
      data$day <- as.POSIXct(data$day, format = "%Y-%m-%dT%H:%M:%S", tz = "UTC")
      
      message("Daily-Engaged-Daten geladen: ", nrow(data), " Einträge")
      return(data)
    }
  )
}

#' Get Page Views Data
#'
#' @param start_date Date or character. Start date (default: 30 days ago, or specify "2021-04-22" for your instance start)
#' @param end_date Date or character. End date (default: today)
#' @param use_cache Logical. Use cached data if available (default: TRUE)
#' @param cache_hours Numeric. Cache validity in hours (default: 6)
#' @return data.frame with page views data
#' @export
get_page_views_data <- function(start_date = NULL, end_date = Sys.Date(),
                                use_cache = TRUE, cache_hours = 6) {
  
  # Set default start_date to 30 days ago if not provided
  if (is.null(start_date)) {
    start_date <- Sys.Date() - 30
  }
  
  cache_key <- paste0("page_views_", start_date, "_", end_date)
  
  # Cache prüfen
  if (use_cache) {
    cached_data <- load_from_cache(cache_key, cache_hours)
    if (!is.null(cached_data)) {
      message("Verwende gecachte Page-Views-Daten")
      return(cached_data)
    }
  }
  
  message("Lade Page-Views-Daten von API...")
  
  endpoint <- paste0("admin/reports/page_view_total_reqs.json?end_date=", end_date, "&start_date=", start_date)
  response_data <- discourse_api_request(endpoint)
  
  data <- data.frame(
    day = character(0),
    page_views = integer(0),
    stringsAsFactors = FALSE
  )
  
  report_data <- response_data$report$data
  
  for (j in 1:length(report_data)) {
    entry <- report_data[[j]]
    data <- rbind(data, data.frame(
      day = entry$x %||% "",
      page_views = entry$y %||% 0,
      stringsAsFactors = FALSE
    ))
  }
  
  # Datum konvertieren
  data$day <- as.POSIXct(data$day, format = "%Y-%m-%dT%H:%M:%S", tz = "UTC")
  
  # Cache speichern
  if (use_cache) {
    save_to_cache(data, cache_key)
  }
  
  message("Page-Views-Daten geladen: ", nrow(data), " Einträge")
  return(data)
}

#' Get Trending Search Terms
#'
#' @param start_date Date or character. Start date (default: 30 days ago, or specify "2021-04-22" for your instance start) 
#' @param end_date Date or character. End date (default: current date)
#' @param use_cache Logical. Use cached data if available (default: TRUE)
#' @param cache_hours Numeric. Cache validity in hours (default: 12)
#' @return data.frame with trending search terms
#' @export
get_trending_search_data <- function(start_date = NULL, end_date = Sys.Date(),
                                     use_cache = TRUE, cache_hours = 12) {
  
  # Set default start_date to 30 days ago if not provided
  if (is.null(start_date)) {
    start_date <- Sys.Date() - 30
  }
  
  cache_key <- paste0("trending_search_", start_date, "_", end_date)
  
  # Cache prüfen
  if (use_cache) {
    cached_data <- load_from_cache(cache_key, cache_hours)
    if (!is.null(cached_data)) {
      message("Verwende gecachte Trending-Search-Daten")
      return(cached_data)
    }
  }
  
  message("Lade Trending-Search-Daten von API...")
  
  endpoint <- paste0("admin/reports/trending_search.json?end_date=", end_date, "&start_date=", start_date)
  response_data <- discourse_api_request(endpoint)
  
  data <- data.frame(
    term = character(0),
    searches = integer(0),
    stringsAsFactors = FALSE
  )
  
  report_data <- response_data$report$data
  
  for (j in 1:length(report_data)) {
    entry <- report_data[[j]]
    data <- rbind(data, data.frame(
      term = entry$term %||% "",
      searches = entry$searches %||% 0,
      stringsAsFactors = FALSE
    ))
  }
  
  # Cache speichern
  if (use_cache) {
    save_to_cache(data, cache_key)
  }
  
  message("Trending-Search-Daten geladen: ", nrow(data), " Suchbegriffe")
  return(data)
}

# Helper function for NULL coalescing
`%||%` <- function(x, y) {
  if (is.null(x) || length(x) == 0 || (is.character(x) && x == "")) y else x
}