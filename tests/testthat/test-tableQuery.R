testthat::test_that("parseColumnSet() works", {

})

testthat::test_that("queryTable() returns a data.frame with 2 rows and expected columns", {
  output <- suppressWarnings(suppressMessages(activityinfo::queryTable(form = personFormId)))
  testthat::expect_true(inherits(output, "data.frame"))
  testthat::expect_true(nrow(output) == 2)
  testthat::expect_true(all(c("X.id", "X.lastEditTime", "NAME", "CHILDREN") %in% names(output)))
})

testthat::test_that("queryTable() returns the number of subrecords in the default subform column", {
  output <- queryTable(form = personFormId, asTibble = TRUE)
  testthat::expect_type(output$CHILDREN, "double")
  testthat::expect_equal(sort(output$CHILDREN), c(6, 6))
  
  # with a filter, the columns are built by the client rather than the server
  filtered <- queryTable(form = personFormId, filter = "NAME == \"Alice\"", asTibble = TRUE, makeNames = FALSE)
  testthat::expect_type(filtered$Children, "double")
  testthat::expect_equal(filtered$Children, 6)
})

testthat::test_that("queryTable() returns a bare subform field as the list of its record ids", {
  children <- queryTable(childrenSubformId, columns = list(id = "_id", parent = "@parent"), asTibble = TRUE)
  output <- queryTable(
    form = personFormId,
    columns = list(id = "_id", children = "CHILDREN", n = "COUNT(CHILDREN._id)"),
    asTibble = TRUE)

  testthat::expect_equal(sort(output$n), c(6, 6))
  testthat::skip_if(is.numeric(output$children), "The server treats a bare subform field as the number of its records.")
  testthat::expect_type(output$children, "character")
  for (i in seq_len(nrow(output))) {
    childIds <- children$id[children$parent == output$id[[i]]]
    testthat::expect_length(childIds, 6)
    testthat::expect_true(all(vapply(childIds, grepl, logical(1), x = output$children[[i]], fixed = TRUE)))
  }
})

# we should start deprecating makeNames
testthat::test_that("queryTable() returns a valid data.frame with the same column names as the input columns if the user gives a specific number of 'columns' as input ", {
  input_parameters <- list(
    form = childrenSubformId,
    "Person name" = "NAME",
    "Date of Birth" = "DOB"
  )

  names_parameters <- names(input_parameters)[-1] # exclude the 'form' parameter
  names_valid <- make.names(names_parameters) # make valid names

  output <- suppressWarnings(suppressMessages((do.call(activityinfo::queryTable, input_parameters))))

  testthat::expect_true(inherits(output, "data.frame"))

  testthat::expect_true(all(names_valid %in% colnames(output)))
})


testthat::test_that("queryTable() returns a single column data.frame if the input is a single column, has expected snapshot content, and provides warning if deprecated parameter is used", {
  input_parameters1 <- list(
    form = personFormId,
    "Person name" = "NAME",
    truncate.strings = TRUE
  )

  input_parameters2 <- list(
    form = personFormId,
    "Person name" = "NAME",
    truncateStrings = FALSE
  )

  input_parameters_incompatible <- list(
    form = personFormId,
    "Person name" = "NAME",
    truncate.strings = TRUE,
    truncateStrings = FALSE
  )

  names_parameters <- names(input_parameters1)[-1] # exclude the 'form' parameter
  names_parameters <- names_parameters[-length(names_parameters)] # exclude truncate parameter
  names_valid <- make.names(names_parameters) # make valid names


  testthat::expect_warning(
    {
      output <- do.call(activityinfo::queryTable, input_parameters1)
    },
    regexp = "truncateStrings"
  )

  testthat::expect_error(testthat::expect_warning({
    outputError <- do.call(activityinfo::queryTable, input_parameters_incompatible)
  }), regexp = "truncateStrings")

  testthat::expect_no_warning({
    output <- do.call(activityinfo::queryTable, input_parameters2)
  })

  testthat::expect_true(inherits(output, "data.frame"))
  testthat::expect_true(all(names_valid %in% colnames(output)))
  testthat::expect_identical(length(colnames(output)), 1L)
  
  testthat::expect_true(all(output$Person.name %in% c("Alice","Bob")))
  testthat::expect_equal(nrow(output), 2)
  
})


testthat::test_that("queryTable() returns missing values (NA's) for the specified column if the corresponding to the column ID is invalid", {
  input_parameters <- list(
    form = childrenSubformId,
    "Serial number" = "INVALID"
  )

  names_param <- names(input_parameters)[-1]
  names_valid <- make.names(names_param)

  output <- suppressWarnings(suppressMessages((do.call(activityinfo::queryTable, input_parameters))))

  testthat::expect_true(inherits(output, "data.frame") & all(names_valid %in% colnames(output)) & all(is.na(output[[names_valid]])))
})


testthat::test_that("queryTable() gives an error if the input 'form' parameter is invalid", {
  testthat::expect_error(suppressWarnings(suppressMessages(activityinfo::queryTable(form = "INVALID"))))
})
