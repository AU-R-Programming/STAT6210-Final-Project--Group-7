#' Rashomon-SPIDER model selection
#'
#' Retain models using a dimension-specific criterion tolerance.
#' @inheritParams spider
#' @param delta Criterion tolerance for model retention.
#' @return An S3 object of class spider.
#' @export
#' @examples
#' set.seed(123)
#' X <- matrix(rnorm(100), ncol = 4)
#' y <- X[, 1] + rnorm(25)
#' spider_rashomon(y, X, p_max = 2, q = 0.5)
spider_rashomon <- function(y, X, p_max, q, m = NULL, delta = 2, family = "gaussian", 
    eval_func = AIC, seed = 123, quantile_type = 1) {
    base <- spider(y, X, p_max = 1, q = q, m = m, family = family, eval_func = eval_func, 
        seed = seed, quantile_type = quantile_type)
    if (!is.numeric(p_max) || length(p_max) != 1 || !is.finite(p_max) || p_max != 
        floor(p_max) || p_max < 1 || p_max > ncol(X)) {
        stop("p_max must be an integer between 1 and ncol(X).")
    }
    if (!is.numeric(delta) || any(!is.finite(delta)) || any(delta < 0) || !(length(delta) %in% 
        c(1, p_max))) {
        stop("delta must be a non-negative number or a vector of length p_max.")
    }
    delta <- rep_len(delta, p_max)
    if (exists(".Random.seed", envir = globalenv())) {
        old_seed <- get(".Random.seed", envir = globalenv())
        on.exit(assign(".Random.seed", old_seed, envir = globalenv()), add = TRUE)
    }
    else {
        on.exit(rm(".Random.seed", envir = globalenv()), add = TRUE)
    }
    set.seed(seed)
    group <- vector("list", p_max)
    group[[1]] <- base$group[[1]]
    criteria <- vector("list", p_max)
    criteria[[1]] <- base$criteria[[1]]
    selected_group <- vector("list", p_max)
    selected_group[[1]] <- base$selected_group[[1]]
    thresholds <- rep(NA_real_, p_max)
    thresholds[1] <- base$thresholds[1]
    id_screening <- base$id_screening
    model_warnings <- base$warnings
    stop_reason <- if (base$last_dim == 0 || p_max == 1) 
        base$stop_reason
    else "reached p_max"
    last_dim <- base$last_dim
    evaluate_model <- function(indices) {
        tryCatch({
            predictors <- X[, indices, drop = FALSE]
            model <- withCallingHandlers(glm(y ~ predictors, family = family), warning = function(w) {
                model_warnings <<- c(model_warnings, conditionMessage(w))
                invokeRestart("muffleWarning")
            })
            score <- withCallingHandlers(eval_func(model), warning = function(w) {
                model_warnings <<- c(model_warnings, conditionMessage(w))
                invokeRestart("muffleWarning")
            })
            if (!isTRUE(model$converged) || anyNA(coef(model)) || !is.numeric(score) || 
                length(score) != 1 || !is.finite(score)) {
                stop("Invalid model or criterion value")
            }
            score
        }, error = function(e) {
            model_warnings <<- c(model_warnings, conditionMessage(e))
            Inf
        })
    }
    if (p_max >= 2 && length(id_screening) > 0) {
        for (d in 2:p_max) {
            parents <- group[[d - 1]][selected_group[[d - 1]], , drop = FALSE]
            if (nrow(parents) == 0) {
                stop_reason <- "no parents"
                break
            }
            candidates <- matrix(integer(0), nrow = 0, ncol = d)
            for (i in seq_len(nrow(parents))) {
                parent <- parents[i, ]
                for (j in setdiff(id_screening, parent)) {
                  candidates <- rbind(candidates, sort(c(parent, j)))
                }
            }
            candidates <- unique(candidates)
            rownames(candidates) <- NULL
            if (nrow(candidates) == 0) {
                stop_reason <- "no candidates"
                break
            }
            if (!is.null(m) && nrow(candidates) > m) {
                candidates <- candidates[sample(nrow(candidates), m), , drop = FALSE]
            }
            group[[d]] <- candidates
            criteria[[d]] <- apply(candidates, 1, evaluate_model)
            valid <- is.finite(criteria[[d]])
            if (!any(valid)) {
                stop_reason <- "no valid candidates"
                break
            }
            thresholds[d] <- min(criteria[[d]][valid]) + delta[d]
            selected_group[[d]] <- which(valid & criteria[[d]] <= thresholds[d])
            last_dim <- d
        }
    }
    meta <- base$meta
    meta$retention <- "tolerance"
    meta$retention_rule <- paste("dimension 1: q-quantile screening;", "dimensions >= 2: criterion <= minimum + delta[d] (ties retained)")
    meta$delta <- delta
    meta$last_dim <- last_dim
    meta$stop_reason <- stop_reason
    meta$warnings <- model_warnings
    meta$p_max <- p_max
    out <- list(group = group, criteria = criteria, selected_group = selected_group, 
        id_screening = id_screening, thresholds = thresholds, meta = meta, seed = seed, 
        warnings = model_warnings, stop_reason = stop_reason, last_dim = last_dim, 
        q = q, m = m, p_max = p_max, family = family, quantile_type = quantile_type, 
        predictor_names = colnames(X))
    class(out) <- "spider"
    out
}
