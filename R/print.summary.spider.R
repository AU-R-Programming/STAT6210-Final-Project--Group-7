#' Print a SPIDER summary
#' @param x A summary.spider object.
#' @param ... Additional arguments.
#' @return The summary object, invisibly.
#' @export
print.summary.spider <- function(x, ...) {
    cat("SPIDER model search summary\n")
    cat("---------------------------\n\n")
    cat("Settings:\n")
    cat("  family:        ", x$family, "\n")
    cat("  q:             ", x$q, "\n")
    cat("  m (cap):       ", if (is.null(x$m)) 
        "none"
    else x$m, "\n")
    cat("  p_max:         ", x$p_max, "\n")
    cat("  quantile type: ", x$quantile_type, "\n")
    cat("  seed:          ", x$seed, "\n\n")
    cat("Screening:\n")
    cat("  ", length(x$screened), " of ", x$n_predictors, " predictors passed screening\n", 
        sep = "")
    if (length(x$screened) > 0) {
        cat("  pool:", paste(x$screened, collapse = ", "), "\n")
    }
    cat("\n")
    cat("Search outcome:\n")
    cat("  stop reason:   ", x$stop_reason, "\n")
    cat("  last dimension:", x$last_dim, "\n\n")
    if (nrow(x$table) > 0) {
        cat("Results by dimension:\n")
        print(x$table, row.names = FALSE, digits = 6)
        cat("\nOverall best model (dimension ", x$best_dim, "):\n", sep = "")
        cat("  ", x$best_model, "\n", sep = "")
        cat("  score: ", format(x$best_score, digits = 6), "\n", sep = "")
    }
    else {
        cat("No valid models were found.\n")
    }
    if (x$n_warnings > 0) {
        cat("\n", x$n_warnings, " warning/error message(s) logged; see $warnings in the spider object.\n", 
            sep = "")
    }
    invisible(x)
}
