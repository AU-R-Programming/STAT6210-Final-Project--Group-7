#' Summarize a SPIDER model search
#' @param object A spider object.
#' @param ... Additional arguments.
#' @return A summary.spider object.
#' @export
summary.spider <- function(object, ...) {
    p <- length(object$criteria[[1]])
    if (!is.null(object$predictor_names) && !anyNA(object$predictor_names) && all(nzchar(object$predictor_names))) {
        nm <- object$predictor_names
    }
    else {
        nm <- paste0("X", seq_len(p))
    }
    n_dim <- object$last_dim
    dim_vec <- seq_len(n_dim)
    n_candidates <- integer(n_dim)
    n_retained <- integer(n_dim)
    threshold <- numeric(n_dim)
    best_model <- character(n_dim)
    best_score <- numeric(n_dim)
    for (d in seq_len(n_dim)) {
        models <- object$group[[d]]
        scores <- object$criteria[[d]]
        n_candidates[d] <- nrow(models)
        n_retained[d] <- length(object$selected_group[[d]])
        threshold[d] <- object$thresholds[d]
        k <- which.min(scores)
        best_model[d] <- paste(nm[models[k, ]], collapse = " + ")
        best_score[d] <- scores[k]
    }
    dim_table <- data.frame(dim = dim_vec, n_candidates = n_candidates, n_retained = n_retained, 
        threshold = threshold, best_model = best_model, best_score = best_score)
    if (nrow(dim_table) > 0) {
        r <- which.min(dim_table$best_score)
        best_overall <- dim_table$best_model[r]
        best_overall_score <- dim_table$best_score[r]
        best_overall_dim <- dim_table$dim[r]
    }
    else {
        best_overall <- NA_character_
        best_overall_score <- NA_real_
        best_overall_dim <- NA_integer_
    }
    out <- list(table = dim_table, best_model = best_overall, best_score = best_overall_score, 
        best_dim = best_overall_dim, stop_reason = object$stop_reason, last_dim = object$last_dim, 
        screened = nm[object$id_screening], n_predictors = p, q = object$q, m = object$m, 
        p_max = object$p_max, family = object$family, quantile_type = object$quantile_type, 
        seed = object$seed, n_warnings = length(object$warnings))
    class(out) <- "summary.spider"
    return(out)
}
