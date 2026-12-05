#' Extract models from a SPIDER object
#' @param object A spider object.
#' @param ... Additional arguments.
#' @return A data frame of evaluated models.
#' @export
extract_models.spider <- function(object, ...) {
    p <- length(object$criteria[[1]])
    nm <- object$predictor_names
    if (is.null(nm) || anyNA(nm) || !all(nzchar(nm))) {
        nm <- paste0("X", seq_len(p))
    }
    dims <- which(!vapply(object$group, is.null, logical(1)))
    pieces <- lapply(dims, function(d) {
        g <- object$group[[d]]
        n <- nrow(g)
        data.frame(dimension = rep(d, n), predictors = apply(g, 1, function(r) paste(nm[r], 
            collapse = " + ")), criterion = object$criteria[[d]], selected = seq_len(n) %in% 
            object$selected_group[[d]], model_key = apply(g, 1, paste, collapse = "-"), 
            stringsAsFactors = FALSE)
    })
    out <- do.call(rbind, pieces)
    rownames(out) <- NULL
    out
}
