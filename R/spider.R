#' SPIDER model selection
#'
#' Explore candidate regression models using predictor screening
#' and criterion-based model retention.
#' @param y Numeric response vector.
#' @param X Numeric predictor matrix.
#' @param p_max Maximum number of predictors per model.
#' @param q Quantile used for model retention.
#' @param m Maximum number of candidates evaluated per growth stage.
#' @param family GLM family.
#' @param eval_func Model evaluation function.
#' @param seed Random seed.
#' @param quantile_type Quantile calculation method.
#' @return An S3 object of class spider.
#' @import stats
#' @import graphics
#' @import grDevices
#' @import utils
#' @export
#' @examples
#' set.seed(123)
#' X <- matrix(rnorm(100), ncol = 4)
#' y <- X[, 1] + rnorm(25)
#' spider(y, X, p_max = 2, q = 0.5)
spider <- function(y, X, p_max, q, m = NULL, family = "gaussian", eval_func = AIC, 
    seed = 123, quantile_type = 1) {
    if (!is.numeric(y) || !is.vector(y) || length(y) < 2) {
        stop("y must be a numeric vector with at least two observations.")
    }
    if (any(!is.finite(y))) {
        stop("y must not contain NA, NaN or Inf.")
    }
    if (!is.matrix(X) || !is.numeric(X)) {
        stop("X must be a numeric matrix.")
    }
    if (ncol(X) < 1) {
        stop("X must contain at least one predictor.")
    }
    if (nrow(X) != length(y)) {
        stop("The number of rows in X must equal the length of y.")
    }
    if (any(!is.finite(X))) {
        stop("X must not contain NA, NaN or Inf.")
    }
    if (!is.numeric(p_max) || length(p_max) != 1 || !is.finite(p_max) || p_max != 
        floor(p_max) || p_max < 1 || p_max > ncol(X)) {
        stop("p_max must be an integer between 1 and ncol(X).")
    }
    if (!is.numeric(q) || length(q) != 1 || !is.finite(q) || q < 0 || q > 1) {
        stop("q must be a numeric value between 0 and 1.")
    }
    if (!is.null(m)) {
        if (!is.numeric(m) || length(m) != 1 || !is.finite(m) || m != floor(m) || 
            m < 1) {
            stop("m must be NULL or a positive integer.")
        }
    }
    valid_families <- c("gaussian", "binomial", "poisson", "Gamma", "inverse.gaussian")
    if (!is.character(family) || length(family) != 1 || is.na(family) || !(family %in% 
        valid_families)) {
        stop("Invalid family.")
    }
    if (family == "binomial") {
        if (any(!(y %in% c(0, 1)))) {
            stop("For binary logistic regression, y must contain only 0 and 1.")
        }
    }
    if (family == "poisson") {
        if (any(y < 0) || any(y != floor(y))) {
            stop("For poisson family, y must contain non-negative integers.")
        }
    }
    if (family %in% c("Gamma", "inverse.gaussian")) {
        if (any(y <= 0)) {
            stop("y must contain strictly positive values for this family.")
        }
    }
    if (!is.function(eval_func)) {
        stop("eval_func must be a function.")
    }
    if (!is.numeric(seed) || length(seed) != 1 || !is.finite(seed) || seed != floor(seed) || 
        seed < 0 || seed > .Machine$integer.max) {
        stop("seed must be a valid non-negative integer.")
    }
    if (!is.numeric(quantile_type) || length(quantile_type) != 1 || !is.finite(quantile_type) || 
        !(quantile_type %in% 1:9)) {
        stop("quantile_type must be an integer between 1 and 9.")
    }
    if (exists(".Random.seed", envir = globalenv())) {
        old_seed <- get(".Random.seed", envir = globalenv())
        on.exit(assign(".Random.seed", old_seed, envir = globalenv()), add = TRUE)
    }
    else {
        on.exit(rm(".Random.seed", envir = globalenv()), add = TRUE)
    }
    set.seed(seed)
    p <- ncol(X)
    group <- vector("list", p_max)
    criteria <- vector("list", p_max)
    selected_group <- vector("list", p_max)
    thresholds <- rep(NA_real_, p_max)
    model_warnings <- character(0)
    stop_reason <- "reached p_max"
    last_dim <- 1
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
            return(score)
        }, error = function(e) {
            model_warnings <<- c(model_warnings, conditionMessage(e))
            return(Inf)
        })
    }
    group[[1]] <- matrix(seq_len(p), ncol = 1)
    criteria[[1]] <- rep(NA_real_, p)
    for (j in seq_len(p)) {
        criteria[[1]][j] <- evaluate_model(j)
    }
    valid <- is.finite(criteria[[1]])
    if (any(valid)) {
        thresholds[1] <- quantile(criteria[[1]][valid], probs = q, type = quantile_type)
        selected_group[[1]] <- which(valid & criteria[[1]] <= thresholds[1])
    }
    else {
        selected_group[[1]] <- integer(0)
        last_dim <- 0
        stop_reason <- "no valid models"
    }
    id_screening <- group[[1]][selected_group[[1]], 1]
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
                available <- setdiff(id_screening, parent)
                for (j in available) {
                  new_model <- sort(c(parent, j))
                  candidates <- rbind(candidates, new_model)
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
            thresholds[d] <- quantile(criteria[[d]][valid], probs = q, type = quantile_type)
            selected_group[[d]] <- which(valid & criteria[[d]] <= thresholds[d])
            last_dim <- d
        }
    }
    out <- list(group = group, criteria = criteria, selected_group = selected_group, 
        id_screening = id_screening, thresholds = thresholds, meta = list(q = q, 
            m = m, p_max = p_max, family = family, quantile_type = quantile_type, 
            seed = seed, eval_func = paste(deparse(substitute(eval_func)), collapse = ""), 
            rng_kind = RNGkind(), n_obs = length(y), n_predictors = p, last_dim = last_dim, 
            stop_reason = stop_reason, warnings = model_warnings, retention_rule = "criterion <= empirical q-quantile within dimension (ties retained)", 
            failure_policy = "failed, non-converged, rank-deficient or non-finite fits get Inf and are never retained", 
            R_version = R.version.string), seed = seed, warnings = model_warnings, 
        stop_reason = stop_reason, last_dim = last_dim, q = q, m = m, p_max = p_max, 
        family = family, quantile_type = quantile_type, predictor_names = colnames(X))
    class(out) <- "spider"
    return(out)
}
