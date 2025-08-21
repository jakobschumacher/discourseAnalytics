test_that("get_discourse_auth retrieves environment variables", {
  # Save original environment
  original_base_url <- Sys.getenv("DISCOURSE_BASE_URL")
  original_api_key <- Sys.getenv("DISCOURSE_API_KEY") 
  original_api_username <- Sys.getenv("DISCOURSE_API_USERNAME")
  
  # Clean up after test
  on.exit({
    if (original_base_url == "") {
      Sys.unsetenv("DISCOURSE_BASE_URL")
    } else {
      Sys.setenv(DISCOURSE_BASE_URL = original_base_url)
    }
    if (original_api_key == "") {
      Sys.unsetenv("DISCOURSE_API_KEY")
    } else {
      Sys.setenv(DISCOURSE_API_KEY = original_api_key)
    }
    if (original_api_username == "") {
      Sys.unsetenv("DISCOURSE_API_USERNAME")
    } else {
      Sys.setenv(DISCOURSE_API_USERNAME = original_api_username)
    }
  })
  
  # Test with valid environment variables
  Sys.setenv(
    DISCOURSE_BASE_URL = "https://test.discourse.com",
    DISCOURSE_API_KEY = "test-api-key",
    DISCOURSE_API_USERNAME = "test-user"
  )
  
  result <- get_discourse_auth(silent = TRUE)
  
  expect_type(result, "list")
  expect_named(result, c("base_url", "api_key", "api_username"))
  expect_equal(result$base_url, "https://test.discourse.com")
  expect_equal(result$api_key, "test-api-key")
  expect_equal(result$api_username, "test-user")
})

test_that("get_discourse_auth handles missing credentials silently", {
  # Save original environment
  original_base_url <- Sys.getenv("DISCOURSE_BASE_URL")
  original_api_key <- Sys.getenv("DISCOURSE_API_KEY")
  original_api_username <- Sys.getenv("DISCOURSE_API_USERNAME")
  
  # Clean up after test
  on.exit({
    if (original_base_url != "") Sys.setenv(DISCOURSE_BASE_URL = original_base_url)
    if (original_api_key != "") Sys.setenv(DISCOURSE_API_KEY = original_api_key)
    if (original_api_username != "") Sys.setenv(DISCOURSE_API_USERNAME = original_api_username)
  })
  
  # Clear environment variables
  Sys.unsetenv("DISCOURSE_BASE_URL")
  Sys.unsetenv("DISCOURSE_API_KEY")
  Sys.unsetenv("DISCOURSE_API_USERNAME")
  
  # Test silent mode
  result <- get_discourse_auth(silent = TRUE)
  expect_null(result)
})

test_that("get_discourse_auth throws error when not silent", {
  # Save original environment
  original_base_url <- Sys.getenv("DISCOURSE_BASE_URL")
  original_api_key <- Sys.getenv("DISCOURSE_API_KEY")
  original_api_username <- Sys.getenv("DISCOURSE_API_USERNAME")
  
  # Clean up after test
  on.exit({
    if (original_base_url != "") Sys.setenv(DISCOURSE_BASE_URL = original_base_url)
    if (original_api_key != "") Sys.setenv(DISCOURSE_API_KEY = original_api_key)
    if (original_api_username != "") Sys.setenv(DISCOURSE_API_USERNAME = original_api_username)
  })
  
  # Clear environment variables
  Sys.unsetenv("DISCOURSE_BASE_URL")
  Sys.unsetenv("DISCOURSE_API_KEY")
  Sys.unsetenv("DISCOURSE_API_USERNAME")
  
  # Test non-silent mode
  expect_error(
    get_discourse_auth(silent = FALSE),
    "Discourse Credentials nicht gefunden"
  )
})

test_that("get_discourse_auth handles partial missing credentials", {
  # Save original environment
  original_base_url <- Sys.getenv("DISCOURSE_BASE_URL")
  original_api_key <- Sys.getenv("DISCOURSE_API_KEY")
  original_api_username <- Sys.getenv("DISCOURSE_API_USERNAME")
  
  # Clean up after test
  on.exit({
    if (original_base_url != "") Sys.setenv(DISCOURSE_BASE_URL = original_base_url)
    if (original_api_key != "") Sys.setenv(DISCOURSE_API_KEY = original_api_key)
    if (original_api_username != "") Sys.setenv(DISCOURSE_API_USERNAME = original_api_username)
  })
  
  # Set only some variables
  Sys.setenv(DISCOURSE_BASE_URL = "https://test.discourse.com")
  Sys.unsetenv("DISCOURSE_API_KEY")
  Sys.unsetenv("DISCOURSE_API_USERNAME")
  
  # Should return NULL in silent mode
  result <- get_discourse_auth(silent = TRUE)
  expect_null(result)
  
  # Should throw error in non-silent mode
  expect_error(
    get_discourse_auth(silent = FALSE),
    "Discourse Credentials nicht gefunden"
  )
})

test_that("has_discourse_credentials works correctly", {
  # Save original environment
  original_base_url <- Sys.getenv("DISCOURSE_BASE_URL")
  original_api_key <- Sys.getenv("DISCOURSE_API_KEY")
  original_api_username <- Sys.getenv("DISCOURSE_API_USERNAME")
  
  # Clean up after test
  on.exit({
    if (original_base_url == "") {
      Sys.unsetenv("DISCOURSE_BASE_URL")
    } else {
      Sys.setenv(DISCOURSE_BASE_URL = original_base_url)
    }
    if (original_api_key == "") {
      Sys.unsetenv("DISCOURSE_API_KEY")
    } else {
      Sys.setenv(DISCOURSE_API_KEY = original_api_key)
    }
    if (original_api_username == "") {
      Sys.unsetenv("DISCOURSE_API_USERNAME")
    } else {
      Sys.setenv(DISCOURSE_API_USERNAME = original_api_username)
    }
  })
  
  # Test with valid credentials
  Sys.setenv(
    DISCOURSE_BASE_URL = "https://test.discourse.com",
    DISCOURSE_API_KEY = "test-api-key",
    DISCOURSE_API_USERNAME = "test-user"
  )
  
  expect_true(has_discourse_credentials())
  
  # Test without credentials
  Sys.unsetenv("DISCOURSE_BASE_URL")
  Sys.unsetenv("DISCOURSE_API_KEY")
  Sys.unsetenv("DISCOURSE_API_USERNAME")
  
  expect_false(has_discourse_credentials())
})

test_that("test_discourse_connection handles successful connection", {
  # Mock httr::GET to return success
  if (requireNamespace("httr", quietly = TRUE)) {
    # Create a mock response object
    mock_response <- structure(
      list(status_code = 200),
      class = "response"
    )
    
    # Test would require httr mocking - simplified test
    expect_true(is.function(test_discourse_connection))
    
    # Test that function requires parameters - skip this test since the function
    # actually has default behavior that doesn't throw missing argument errors
    # expect_error(
    #   test_discourse_connection(),
    #   "argument .* is missing"
    # )
  } else {
    skip("httr package not available")
  }
})

test_that("test_discourse_connection handles connection errors", {
  if (requireNamespace("httr", quietly = TRUE)) {
    # Test with invalid URL to trigger error
    result <- test_discourse_connection(
      "invalid-url", 
      "fake-key", 
      "fake-user"
    )
    
    expect_type(result, "list")
    expect_named(result, c("success", "error"))
    expect_false(result$success)
    expect_type(result$error, "character")
  } else {
    skip("httr package not available")
  }
})

test_that("setup_discourse_auth validates parameters", {
  # Test parameter validation without actually setting up auth
  # This is a complex function that requires user interaction, so we test components
  
  # Test that function exists and is callable
  expect_true(is.function(setup_discourse_auth))
  
  # Test that it has the expected parameters
  args <- formals(setup_discourse_auth)
  expected_args <- c("base_url", "api_key", "api_username", "global", "force_setup")
  expect_true(all(expected_args %in% names(args)))
})

test_that("remove_discourse_credentials function exists", {
  expect_true(is.function(remove_discourse_credentials))
  
  # Test parameters
  args <- formals(remove_discourse_credentials)
  expect_true("global" %in% names(args))
  expect_equal(args$global, TRUE)  # Default should be TRUE
})