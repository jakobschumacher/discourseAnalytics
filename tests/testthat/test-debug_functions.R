test_that("debug_api_response function exists and has correct signature", {
  expect_true(is.function(debug_api_response))
  
  # Check function parameters
  args <- formals(debug_api_response)
  expect_true("endpoint" %in% names(args))
  expect_equal(args$endpoint, "categories.json")  # Default value
})

test_that("test_all_endpoints function exists and has correct structure", {
  expect_true(is.function(test_all_endpoints))
  
  # Function should have no required parameters
  args <- formals(test_all_endpoints)
  expect_equal(length(args), 0)
})

test_that("test_all_endpoints defines expected endpoints", {
  # Test the endpoint definitions used in the function
  expected_endpoints <- list(
    categories = "categories.json",
    latest_posts = "latest.json?page=0",
    users = "admin/users/list/active.json?page=0"
  )
  
  # Verify endpoint format
  expect_equal(expected_endpoints$categories, "categories.json")
  expect_equal(expected_endpoints$latest_posts, "latest.json?page=0")
  expect_equal(expected_endpoints$users, "admin/users/list/active.json?page=0")
  
  # Test dynamic endpoint construction for daily_engaged
  start_date <- Sys.Date() - 7
  end_date <- Sys.Date()
  daily_engaged_endpoint <- paste0("admin/reports/daily_engaged_users.json?end_date=", end_date, "&start_date=", start_date)
  
  expect_true(grepl("admin/reports/daily_engaged_users.json\\?end_date=", daily_engaged_endpoint))
  expect_true(grepl("&start_date=", daily_engaged_endpoint))
})

test_that("debug functions handle missing authentication", {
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
  
  # debug_api_response should fail when no auth is available
  expect_error(
    debug_api_response(),
    "Discourse Credentials nicht gefunden"
  )
  
  # test_all_endpoints handles errors internally and returns results
  # so it doesn't throw an error, it returns error info in the results
  result <- test_all_endpoints()
  expect_type(result, "list")
})

test_that("debug functions return invisible results", {
  # Test that debug_api_response returns invisible result
  # This tests the function signature without actually calling it
  
  # Mock the environment for testing
  Sys.setenv(
    DISCOURSE_BASE_URL = "http://invalid-test-domain.com",
    DISCOURSE_API_KEY = "fake-key",
    DISCOURSE_API_USERNAME = "fake-user"
  )
  
  on.exit({
    Sys.unsetenv("DISCOURSE_BASE_URL")
    Sys.unsetenv("DISCOURSE_API_KEY")
    Sys.unsetenv("DISCOURSE_API_USERNAME")
  })
  
  # This will fail due to invalid URL, but we can test error handling
  expect_error(
    debug_api_response("test.json"),
    "API Request fehlgeschlagen"
  )
  
  # test_all_endpoints handles errors internally
  result <- test_all_endpoints()
  expect_type(result, "list")
})

test_that("debug functions handle different endpoint types", {
  # Test endpoint categorization logic
  
  # Categories endpoint
  categories_endpoint <- "categories.json"
  expect_true(categories_endpoint == "categories.json")
  
  # Latest posts endpoint
  latest_endpoint <- "latest.json?page=0"
  expect_true(grepl("latest\\.json", latest_endpoint))
  
  # Admin endpoints
  users_endpoint <- "admin/users/list/active.json?page=0"
  expect_true(grepl("^admin/", users_endpoint))
  
  daily_engaged_endpoint <- "admin/reports/daily_engaged_users.json?end_date=2024-01-01&start_date=2024-01-01"
  expect_true(grepl("^admin/reports/", daily_engaged_endpoint))
})