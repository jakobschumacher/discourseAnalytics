#' Debug API Response Structure
#'
#' @param endpoint Character. API endpoint to test
#' @export
debug_api_response <- function(endpoint = "categories.json") {
  
  cat("=== API RESPONSE DEBUG ===\n")
  cat("Endpoint:", endpoint, "\n\n")
  
  auth <- get_discourse_auth()
  response_data <- discourse_api_request(endpoint)
  
  cat("1. Raw Response Structure:\n")
  str(response_data, max.level = 2)
  
  cat("\n2. Top-level names:\n")
  print(names(response_data))
  
  if (endpoint == "categories.json") {
    cat("\n3. Category List Structure:\n")
    if (!is.null(response_data$category_list)) {
      cat("category_list names:", names(response_data$category_list), "\n")
      
      if (!is.null(response_data$category_list$categories)) {
        categories <- response_data$category_list$categories
        cat("Number of categories:", nrow(categories), "\n")
        cat("Category column names:", paste(names(categories), collapse = ", "), "\n")
      }
    }
  }
  
  if (grepl("latest\\.json", endpoint)) {
    cat("\n3. Topics Structure:\n")
    if (!is.null(response_data$topic_list$topics)) {
      topics <- response_data$topic_list$topics
      cat("Number of topics:", nrow(topics), "\n")
      cat("Topics column names:", paste(names(topics), collapse = ", "), "\n")
      
      # Zeige erste Zeile als Beispiel
      if (nrow(topics) > 0) {
        cat("\n4. First Topic Example:\n")
        first_topic <- topics[1, ]
        cat("ID:", first_topic$id, "\n")
        cat("Title:", substr(first_topic$title, 1, 50), "...\n")
        cat("Posts count:", first_topic$posts_count %||% "NULL", "\n")
        cat("Views:", first_topic$views %||% "NULL", "\n")
      }
    }
  }
  
  return(invisible(response_data))
}

#' Test All API Endpoints
#'
#' @export
test_all_endpoints <- function() {
  
  endpoints <- list(
    categories = "categories.json",
    latest_posts = "latest.json?page=0",
    users = "admin/users/list/active.json?page=0",
    daily_engaged = paste0("admin/reports/daily_engaged_users.json?end_date=", Sys.Date(), "&start_date=", Sys.Date() - 7)
  )
  
  results <- list()
  
  for (name in names(endpoints)) {
    cat("\n=== Testing", name, "===\n")
    
    tryCatch({
      response <- discourse_api_request(endpoints[[name]])
      cat("✓ Success - Top level keys:", paste(names(response), collapse = ", "), "\n")
      results[[name]] <- list(success = TRUE, keys = names(response))
    }, error = function(e) {
      cat("❌ Error:", e$message, "\n")
      results[[name]] <- list(success = FALSE, error = e$message)
    })
  }
  
  return(invisible(results))
}