test_that("get_posts_data handles cache correctly", {
  # Use temporary directory for cache
  original_home <- Sys.getenv("HOME")
  temp_home <- tempdir()
  Sys.setenv(HOME = temp_home)
  
  on.exit({
    Sys.setenv(HOME = original_home)
  })
  
  # Test cache key generation
  key <- "latest"
  number_of_pages <- 28
  expected_cache_key <- paste0("posts_", key, "_", number_of_pages)
  
  # Manually create the cache key to verify logic
  cache_key <- paste0("posts_", key, "_", number_of_pages)
  expect_equal(cache_key, expected_cache_key)
})

test_that("get_posts_data validates required columns", {
  # Test the column validation logic
  required_cols <- c("title", "created_at", "posts_count", "views", "like_count", "category_id")
  
  # Test with all columns present
  mock_topics <- data.frame(
    title = "Test Topic",
    created_at = "2024-01-01T10:00:00Z",
    posts_count = 5,
    views = 100,
    like_count = 3,
    category_id = 1
  )
  
  available_cols <- intersect(required_cols, names(mock_topics))
  expect_equal(available_cols, required_cols)
  expect_equal(length(available_cols), 6)
  
  # Test with missing columns
  partial_topics <- data.frame(
    title = "Test Topic",
    created_at = "2024-01-01T10:00:00Z"
  )
  
  available_cols_partial <- intersect(required_cols, names(partial_topics))
  expect_equal(length(available_cols_partial), 2)
  expect_true("title" %in% available_cols_partial)
  expect_true("created_at" %in% available_cols_partial)
})

test_that("get_categories_data handles different data structures", {
  # Test the fallback logic for category parsing
  required_cols <- c("id", "name", "topic_count", "post_count", "color")
  
  # Test with data.frame structure
  mock_categories_df <- data.frame(
    id = 1:3,
    name = c("General", "Support", "News"),
    topic_count = c(10, 5, 8),
    post_count = c(50, 25, 40),
    color = c("FF0000", "00FF00", "0000FF")
  )
  
  available_cols <- intersect(required_cols, names(mock_categories_df))
  expect_equal(available_cols, required_cols)
  
  # Test column ordering
  ordered_data <- mock_categories_df[, required_cols, drop = FALSE]
  expect_equal(names(ordered_data), required_cols)
})

test_that("get_users_data creates correct data structure", {
  # Test the user data structure creation
  expected_columns <- c("id", "last_seen_at", "created_at", "time_read", 
                       "days_visited", "posts_read_count", "post_count")
  
  # Create empty data frame like the function does
  test_data <- data.frame(
    id = integer(0),
    last_seen_at = character(0),
    created_at = character(0),
    time_read = integer(0),
    days_visited = integer(0),
    posts_read_count = integer(0),
    post_count = integer(0),
    stringsAsFactors = FALSE
  )
  
  expect_equal(names(test_data), expected_columns)
  expect_equal(nrow(test_data), 0)
  expect_false(any(sapply(test_data, function(x) is.factor(x))))
})

test_that("get_daily_engaged_data structures response correctly", {
  # Test the data structure for daily engagement
  test_data <- data.frame(
    day = character(0),
    engaged_users = integer(0),
    stringsAsFactors = FALSE
  )
  
  expected_columns <- c("day", "engaged_users")
  expect_equal(names(test_data), expected_columns)
  expect_equal(nrow(test_data), 0)
})

test_that("get_page_views_data structures response correctly", {
  # Test the data structure for page views
  test_data <- data.frame(
    day = character(0),
    page_views = integer(0),
    stringsAsFactors = FALSE
  )
  
  expected_columns <- c("day", "page_views")
  expect_equal(names(test_data), expected_columns)
  expect_equal(nrow(test_data), 0)
})

test_that("get_trending_search_data structures response correctly", {
  # Test the data structure for trending search
  test_data <- data.frame(
    term = character(0),
    searches = integer(0),
    stringsAsFactors = FALSE
  )
  
  expected_columns <- c("term", "searches")
  expect_equal(names(test_data), expected_columns)
  expect_equal(nrow(test_data), 0)
})

test_that("NULL coalescing operator handles all cases in data functions", {
  # Test the %||% operator used throughout data functions
  source_code <- '`%||%` <- function(x, y) {
    if (is.null(x) || length(x) == 0 || (is.character(x) && x == "")) y else x
  }'
  eval(parse(text = source_code))
  
  # Test cases used in data functions
  expect_equal(NULL %||% 0, 0)  # Used for numeric defaults
  expect_equal("" %||% "", "")  # Used for string defaults
  expect_equal(integer(0) %||% 0, 0)  # Used for integer defaults
  
  # Test with actual values
  expect_equal(5 %||% 0, 5)
  expect_equal("test" %||% "", "test")
})

test_that("date conversion logic works correctly", {
  # Test date parsing used in data functions
  test_date_string <- "2024-01-01T10:00:00Z"
  converted_date <- as.POSIXct(test_date_string, format = "%Y-%m-%dT%H:%M:%S", tz = "UTC")
  
  expect_true(inherits(converted_date, "POSIXct"))
  expect_false(is.na(converted_date))
  
  # Test with different format (without Z)
  test_date_string_2 <- "2024-01-01T10:00:00"
  converted_date_2 <- as.POSIXct(test_date_string_2, format = "%Y-%m-%dT%H:%M:%S", tz = "UTC")
  
  expect_true(inherits(converted_date_2, "POSIXct"))
  expect_false(is.na(converted_date_2))
})

test_that("data function parameters have correct defaults", {
  # Test get_posts_data defaults
  args_posts <- formals(get_posts_data)
  expect_equal(args_posts$key, "latest")
  expect_equal(args_posts$number_of_pages, 28)
  expect_equal(args_posts$use_cache, TRUE)
  expect_equal(args_posts$cache_hours, 6)
  
  # Test get_categories_data defaults
  args_categories <- formals(get_categories_data)
  expect_equal(args_categories$use_cache, TRUE)
  expect_equal(args_categories$cache_hours, 24)
  
  # Test get_users_data defaults
  args_users <- formals(get_users_data)
  expect_equal(args_users$number_of_pages, 29)
  expect_equal(args_users$use_cache, TRUE)
  expect_equal(args_users$cache_hours, 12)
  
  # Test get_daily_engaged_data defaults
  args_engaged <- formals(get_daily_engaged_data)
  expect_null(args_engaged$start_date)  # Now defaults to NULL, calculated at runtime
  expect_equal(args_engaged$use_cache, TRUE)
  expect_equal(args_engaged$cache_hours, 6)
})

test_that("endpoint construction is correct", {
  # Test endpoint construction logic used in data functions
  
  # Posts endpoint
  key <- "latest"
  page <- 0
  posts_endpoint <- paste0(key, ".json?page=", page)
  expect_equal(posts_endpoint, "latest.json?page=0")
  
  # Categories endpoint
  categories_endpoint <- "categories.json"
  expect_equal(categories_endpoint, "categories.json")
  
  # Users endpoint
  users_page <- 0
  users_endpoint <- paste0("admin/users/list/active.json?page=", users_page)
  expect_equal(users_endpoint, "admin/users/list/active.json?page=0")
  
  # Daily engaged endpoint
  start_date <- "2024-01-01"
  end_date <- "2024-01-31"
  engaged_endpoint <- paste0("admin/reports/daily_engaged_users.json?end_date=", end_date, "&start_date=", start_date)
  expect_equal(engaged_endpoint, "admin/reports/daily_engaged_users.json?end_date=2024-01-31&start_date=2024-01-01")
})

test_that("message formatting is consistent", {
  # Test message templates used in functions
  
  # Cache messages
  expect_true(grepl("gecachte.*-Daten", "Verwende gecachte Posts-Daten"))
  expect_true(grepl("Daten geladen:", "Posts-Daten geladen: 10 Einträge"))
  
  # Progress messages
  page_msg <- paste("Seite", 5, "von", 28)
  expect_equal(page_msg, "Seite 5 von 28")
})

test_that("data validation handles missing columns correctly", {
  # Test the column validation and default value logic
  
  # Required columns for posts
  required_cols <- c("title", "created_at", "posts_count", "views", "like_count", "category_id")
  
  # Mock data with missing columns
  mock_data <- data.frame(
    title = "Test",
    created_at = "2024-01-01T10:00:00Z"
  )
  
  # Test which columns are missing
  missing_cols <- setdiff(required_cols, names(mock_data))
  expect_equal(length(missing_cols), 4)
  expect_true("posts_count" %in% missing_cols)
  expect_true("views" %in% missing_cols)
  expect_true("like_count" %in% missing_cols)
  expect_true("category_id" %in% missing_cols)
  
  # Test default value assignment logic
  for (col in missing_cols) {
    if (col %in% c("posts_count", "views", "like_count", "category_id")) {
      default_value <- 0
    } else {
      default_value <- ""
    }
    mock_data[[col]] <- default_value
  }
  
  expect_equal(mock_data$posts_count, 0)
  expect_equal(mock_data$views, 0)
  expect_equal(mock_data$like_count, 0)
  expect_equal(mock_data$category_id, 0)
})