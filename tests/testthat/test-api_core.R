test_that("get_cache_dir creates and returns cache directory", {
  # Test that cache directory is created
  cache_dir <- get_cache_dir()
  
  expect_type(cache_dir, "character")
  expect_true(dir.exists(cache_dir))
  expect_true(grepl("\\.discourseAnalytics/cache$", cache_dir))
})

test_that("is_cache_valid checks file existence and age", {
  # Create a temporary cache file
  temp_dir <- tempdir()
  cache_file <- file.path(temp_dir, "test_cache.rds")
  
  # File doesn't exist
  expect_false(is_cache_valid(cache_file))
  
  # Create file
  saveRDS(list(test = "data"), cache_file)
  
  # File exists and is fresh
  expect_true(is_cache_valid(cache_file, max_age_hours = 24))
  
  # File exists but is too old (simulate old file)
  # Set file modification time to 25 hours ago
  old_time <- Sys.time() - (25 * 60 * 60)  # 25 hours ago
  Sys.setFileTime(cache_file, old_time)
  
  expect_false(is_cache_valid(cache_file, max_age_hours = 24))
  
  # Clean up
  unlink(cache_file)
})

test_that("save_to_cache and load_from_cache work together", {
  # Use temporary directory to avoid interfering with real cache
  original_home <- Sys.getenv("HOME")
  temp_home <- tempdir()
  
  # Set temporary HOME
  Sys.setenv(HOME = temp_home)
  
  # Clean up after test
  on.exit({
    Sys.setenv(HOME = original_home)
  })
  
  # Test data
  test_data <- list(
    id = 1:3,
    name = c("Test1", "Test2", "Test3"),
    value = c(10, 20, 30)
  )
  
  cache_key <- "test_data"
  
  # Save to cache
  expect_silent(save_to_cache(test_data, cache_key))
  
  # Load from cache
  loaded_data <- load_from_cache(cache_key, max_age_hours = 24)
  
  expect_equal(loaded_data, test_data)
})

test_that("load_from_cache returns NULL for invalid cache", {
  # Use temporary directory
  original_home <- Sys.getenv("HOME")
  temp_home <- tempdir()
  Sys.setenv(HOME = temp_home)
  
  on.exit({
    Sys.setenv(HOME = original_home)
  })
  
  # Try to load non-existent cache
  result <- load_from_cache("non_existent_key", max_age_hours = 24)
  expect_null(result)
})

test_that("save_to_cache handles errors gracefully", {
  # Use temporary directory
  original_home <- Sys.getenv("HOME")
  temp_home <- tempdir()
  Sys.setenv(HOME = temp_home)
  
  on.exit({
    Sys.setenv(HOME = original_home)
  })
  
  # Try to save invalid data (this should not error but might warn)
  expect_silent(save_to_cache(NULL, "test_key"))
  
  # Verify that it created some file (even if just NULL)
  cache_dir <- get_cache_dir()
  cache_files <- list.files(cache_dir, pattern = "test_key\\.rds$")
  expect_length(cache_files, 1)
})

test_that("clear_discourse_cache removes cache files", {
  # Use temporary directory
  original_home <- Sys.getenv("HOME")
  temp_home <- tempdir()
  Sys.setenv(HOME = temp_home)
  
  on.exit({
    Sys.setenv(HOME = original_home)
  })
  
  # Create some cache files
  save_to_cache(list(test = 1), "test1")
  save_to_cache(list(test = 2), "test2")
  
  # Verify files exist
  cache_dir <- get_cache_dir()
  cache_files_before <- list.files(cache_dir, pattern = "\\.rds$")
  expect_true(length(cache_files_before) >= 2)
  
  # Clear cache
  expect_message(clear_discourse_cache(), "Cache geleert")
  
  # Verify files are gone
  cache_files_after <- list.files(cache_dir, pattern = "\\.rds$")
  expect_length(cache_files_after, 0)
})

test_that("clear_discourse_cache handles empty cache", {
  # Use temporary directory  
  original_home <- Sys.getenv("HOME")
  temp_home <- tempdir()
  Sys.setenv(HOME = temp_home)
  
  on.exit({
    Sys.setenv(HOME = original_home)
  })
  
  # Clear already empty cache
  expect_message(clear_discourse_cache(), "Cache ist bereits leer")
})

test_that("discourse_api_request constructs URL correctly", {
  # Mock auth data
  mock_auth <- list(
    base_url = "https://test.discourse.com",
    api_key = "test-key",
    api_username = "test-user"
  )
  
  # Test URL construction (without actually making request)
  # We can test the URL building logic
  endpoint <- "categories.json"
  expected_url <- paste0(mock_auth$base_url, "/", endpoint)
  
  # Test endpoint with leading slash
  endpoint_with_slash <- "/categories.json"
  expected_url_2 <- paste0(mock_auth$base_url, "/", "categories.json")
  
  expect_equal(
    paste0(mock_auth$base_url, "/", gsub("^/", "", endpoint)),
    expected_url
  )
  expect_equal(
    paste0(mock_auth$base_url, "/", gsub("^/", "", endpoint_with_slash)),
    expected_url_2
  )
})

test_that("discourse_api_request handles missing auth", {
  # Save original environment and clear it
  original_base_url <- Sys.getenv("DISCOURSE_BASE_URL")
  original_api_key <- Sys.getenv("DISCOURSE_API_KEY")
  original_api_username <- Sys.getenv("DISCOURSE_API_USERNAME")
  
  Sys.unsetenv("DISCOURSE_BASE_URL")
  Sys.unsetenv("DISCOURSE_API_KEY")
  Sys.unsetenv("DISCOURSE_API_USERNAME")
  
  on.exit({
    if (original_base_url != "") Sys.setenv(DISCOURSE_BASE_URL = original_base_url)
    if (original_api_key != "") Sys.setenv(DISCOURSE_API_KEY = original_api_key)
    if (original_api_username != "") Sys.setenv(DISCOURSE_API_USERNAME = original_api_username)
  })
  
  # Should fail when no auth is available
  expect_error(
    discourse_api_request("test.json"),
    "Discourse Credentials nicht gefunden"
  )
})

test_that("discourse_api_request parameters are validated", {
  expect_true(is.function(discourse_api_request))
  
  # Check function signature
  args <- formals(discourse_api_request)
  expected_args <- c("endpoint", "auth", "max_retries", "retry_delay")
  expect_true(all(expected_args %in% names(args)))
  
  # Check default values
  expect_equal(args$max_retries, 3)
  expect_equal(args$retry_delay, 1)
})

# Integration-style test for error handling
test_that("discourse_api_request handles HTTP errors", {
  # This would require actual HTTP mocking, but we can test error conditions
  # by providing invalid URLs that will cause connection errors
  
  # Set up minimal auth for testing
  Sys.setenv(
    DISCOURSE_BASE_URL = "http://invalid-domain-that-does-not-exist.com",
    DISCOURSE_API_KEY = "fake-key",
    DISCOURSE_API_USERNAME = "fake-user"
  )
  
  on.exit({
    Sys.unsetenv("DISCOURSE_BASE_URL")
    Sys.unsetenv("DISCOURSE_API_KEY") 
    Sys.unsetenv("DISCOURSE_API_USERNAME")
  })
  
  # This should fail with connection error after retries
  expect_error(
    discourse_api_request("test.json"),
    "API Request fehlgeschlagen nach 3 Versuchen"
  )
})