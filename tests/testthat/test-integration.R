test_that("package loads without errors", {
  expect_true(requireNamespace("discourseAnalytics", quietly = TRUE))
})

test_that("all exported functions are accessible", {
  # Test that all functions in NAMESPACE are available
  exported_functions <- c(
    "check_discourse_status",
    "clear_discourse_cache", 
    "debug_api_response",
    "discourse_help",
    "get_all_discourse_data",
    "get_categories_data",
    "get_current_year_range",
    "get_daily_engaged_data",
    "get_date_range",
    "get_discourse_auth",
    "get_page_views_data",
    "get_posts_data",
    "get_trending_search_data",
    "get_users_data",
    "has_discourse_credentials",
    "parse_date_input",
    "remove_discourse_credentials",
    "setup_discourse_auth",
    "test_all_endpoints"
  )
  
  for (func_name in exported_functions) {
    expect_true(exists(func_name), 
                info = paste("Function", func_name, "should be exported"))
    expect_true(is.function(get(func_name)), 
                info = paste(func_name, "should be a function"))
  }
})

test_that("package dependencies are available", {
  required_packages <- c("httr", "jsonlite")
  
  for (pkg in required_packages) {
    expect_true(requireNamespace(pkg, quietly = TRUE),
                info = paste("Required package", pkg, "should be available"))
  }
})

test_that("help functions work without authentication", {
  # These functions should work without API credentials
  # These functions produce output, so we test that they work without errors
  expect_output(discourse_help(), "DISCOURSE ANALYTICS PACKAGE")
  expect_output(check_discourse_status(), "DISCOURSE ANALYTICS STATUS")
})

test_that("utility functions work independently", {
  # Test utility functions that don't require API access
  
  # Date parsing
  expect_equal(parse_date_input("2024-01-01"), as.Date("2024-01-01"))
  expect_equal(parse_date_input(NULL), Sys.Date())
  
  # Date ranges
  range_30 <- get_date_range(30)
  expect_equal(range_30$end_date, Sys.Date())
  expect_equal(range_30$start_date, Sys.Date() - 30)
  
  year_range <- get_current_year_range()
  expect_equal(year_range$end_date, Sys.Date())
  expect_true(year_range$start_date <= Sys.Date())
})

test_that("cache functions work independently", {
  # Use temporary directory
  original_home <- Sys.getenv("HOME")
  temp_home <- tempdir()
  Sys.setenv(HOME = temp_home)
  
  on.exit({
    Sys.setenv(HOME = original_home)
  })
  
  # Clear cache should work even if empty
  expect_message(clear_discourse_cache(), "Cache")
  
  # Cache directory should be created
  cache_dir <- get_cache_dir()
  expect_true(dir.exists(cache_dir))
})

test_that("authentication functions handle missing credentials gracefully", {
  # Save original environment
  original_base_url <- Sys.getenv("DISCOURSE_BASE_URL")
  original_api_key <- Sys.getenv("DISCOURSE_API_KEY")
  original_api_username <- Sys.getenv("DISCOURSE_API_USERNAME")
  
  # Clear environment variables
  Sys.unsetenv("DISCOURSE_BASE_URL")
  Sys.unsetenv("DISCOURSE_API_KEY")
  Sys.unsetenv("DISCOURSE_API_USERNAME")
  
  on.exit({
    if (original_base_url != "") Sys.setenv(DISCOURSE_BASE_URL = original_base_url)
    if (original_api_key != "") Sys.setenv(DISCOURSE_API_KEY = original_api_key)
    if (original_api_username != "") Sys.setenv(DISCOURSE_API_USERNAME = original_api_username)
  })
  
  # has_discourse_credentials should return FALSE
  expect_false(has_discourse_credentials())
  
  # get_discourse_auth should return NULL in silent mode
  expect_null(get_discourse_auth(silent = TRUE))
  
  # get_discourse_auth should error in non-silent mode
  expect_error(get_discourse_auth(silent = FALSE), "Credentials nicht gefunden")
})

test_that("data functions require authentication", {
  # Save original environment
  original_base_url <- Sys.getenv("DISCOURSE_BASE_URL")
  original_api_key <- Sys.getenv("DISCOURSE_API_KEY")
  original_api_username <- Sys.getenv("DISCOURSE_API_USERNAME")
  
  # Clear environment variables
  Sys.unsetenv("DISCOURSE_BASE_URL")
  Sys.unsetenv("DISCOURSE_API_KEY")
  Sys.unsetenv("DISCOURSE_API_USERNAME")
  
  on.exit({
    if (original_base_url != "") Sys.setenv(DISCOURSE_BASE_URL = original_base_url)
    if (original_api_key != "") Sys.setenv(DISCOURSE_API_KEY = original_api_key)
    if (original_api_username != "") Sys.setenv(DISCOURSE_API_USERNAME = original_api_username)
  })
  
  # All data functions should fail without credentials
  data_functions <- c(
    "get_posts_data",
    "get_categories_data", 
    "get_users_data",
    "get_daily_engaged_data",
    "get_page_views_data",
    "get_trending_search_data",
    "get_all_discourse_data"
  )
  
  for (func_name in data_functions) {
    func <- get(func_name)
    expect_error(func(), "Credentials nicht gefunden",
                 info = paste(func_name, "should require credentials"))
  }
})

test_that("function parameter validation works", {
  # Test parameter validation for utility functions
  
  # parse_date_input should handle invalid dates
  expect_error(parse_date_input("invalid-date"), "Ungültiges Datumsformat")
  expect_error(parse_date_input("2024-13-01"), "Ungültiges Datumsformat")
  
  # get_date_range should handle different inputs
  expect_silent(get_date_range(0))
  expect_silent(get_date_range(365))
  expect_silent(get_date_range(1))
})

test_that("message and error consistency", {
  # Test that messages are in German and consistent
  
  # Error messages should be in German
  expect_error(parse_date_input("invalid"), "Ungültiges Datumsformat")
  
  # Cache messages should be consistent
  original_home <- Sys.getenv("HOME")
  temp_home <- tempdir()
  Sys.setenv(HOME = temp_home)
  
  on.exit({
    Sys.setenv(HOME = original_home)
  })
  
  expect_message(clear_discourse_cache(), "Cache.*leer", ignore.case = TRUE)
})

test_that("package structure is valid", {
  # Test that the package has proper structure
  
  # DESCRIPTION file should exist
  desc_path <- system.file("DESCRIPTION", package = "discourseAnalytics")
  if (desc_path != "") {
    expect_true(file.exists(desc_path))
  }
  
  # NAMESPACE should be properly generated
  namespace_path <- system.file("NAMESPACE", package = "discourseAnalytics")
  if (namespace_path != "") {
    expect_true(file.exists(namespace_path))
  }
})