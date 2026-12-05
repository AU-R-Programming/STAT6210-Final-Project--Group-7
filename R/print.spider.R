#' Print a SPIDER object
#' @param x A spider object.
#' @param ... Additional arguments.
#' @return The object, invisibly.
#' @export
print.spider <- function(x, ...) {
    mt <- x$meta
    cat("<spider> model search\n")
    cat("  family:", mt$family, " | q =", mt$q, " | m =", if (is.null(mt$m)) 
        "none"
    else mt$m, " | p_max =", mt$p_max, " | seed =", mt$seed, "\n")
    if (!is.null(mt$delta)) {
        cat("  Rashomon-SPIDER tolerance delta (d >= 2):", paste(mt$delta[-1], collapse = ", "), 
            "\n")
    }
    cat("  screened predictors:", length(x$id_screening), "of", mt$n_predictors, 
        "\n")
    cat("  completed dimension:", mt$last_dim, " | stop reason:", mt$stop_reason, 
        "\n")
    for (d in seq_len(mt$last_dim)) {
        cat(sprintf("  dim %d: %d evaluated, %d retained, threshold = %.3f\n", d, 
            nrow(x$group[[d]]), length(x$selected_group[[d]]), x$thresholds[d]))
    }
    if (length(mt$warnings) > 0) {
        cat("  ", length(mt$warnings), " warning(s) logged in $meta$warnings\n", 
            sep = "")
    }
    invisible(x)
}
