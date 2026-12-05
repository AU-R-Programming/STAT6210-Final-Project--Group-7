#' Extract evaluated models
#' @param object A model search object.
#' @param ... Additional arguments.
#' @return A data frame of evaluated models.
#' @export
#' @examples
#' set.seed(123)
#' X <- matrix(rnorm(100), ncol = 4)
#' y <- X[, 1] + rnorm(25)
#' fit <- spider(y, X, p_max = 2, q = 0.5)
#' extract_models(fit)
extract_models <- function(object, ...) {
    UseMethod("extract_models")
}
