#' Visualize a SPIDER model search
#' @param x A spider object.
#' @param ask Whether to pause between plots.
#' @param ... Additional graphical arguments.
#' @return The object, invisibly.
#' @export
plot.spider <- function(x, ask = dev.interactive(), ...) {
    n_dim <- x$last_dim
    if (n_dim == 0) {
        plot.new()
        title(main = "SPIDER: criterion values by dimension")
        text(0.5, 0.5, "No valid models to plot")
        return(invisible(x))
    }
    if (ask) {
        old_ask <- devAskNewPage(TRUE)
        on.exit(devAskNewPage(old_ask))
    }
    dim_vec <- numeric(0)
    pos_vec <- numeric(0)
    score <- numeric(0)
    retained <- logical(0)
    for (d in seq_len(n_dim)) {
        s <- x$criteria[[d]]
        ok <- is.finite(s)
        ret <- seq_along(s) %in% x$selected_group[[d]]
        s <- s[ok]
        ret <- ret[ok]
        k <- length(s)
        offset <- if (k > 1) 
            seq(-0.2, 0.2, length.out = k)
        else 0
        dim_vec <- c(dim_vec, rep(d, k))
        pos_vec <- c(pos_vec, d + offset)
        score <- c(score, s)
        retained <- c(retained, ret)
    }
    plot(pos_vec, score, col = ifelse(retained, "steelblue", "grey60"), pch = 19, 
        xaxt = "n", xlim = c(0.5, n_dim + 0.5), ylim = range(c(score, x$thresholds[seq_len(n_dim)]), 
            na.rm = TRUE), xlab = "Model dimension (number of predictors)", ylab = "Criterion value (lower is better)", 
        main = "Criterion values by dimension", ...)
    axis(1, at = seq_len(n_dim))
    segments(x0 = seq_len(n_dim) - 0.3, x1 = seq_len(n_dim) + 0.3, y0 = x$thresholds[seq_len(n_dim)], 
        col = "red", lwd = 2)
    legend("topright", legend = c("retained", "not retained", "q-quantile threshold"), 
        col = c("steelblue", "grey60", "red"), pch = c(19, 19, NA), lty = c(NA, NA, 
            1), lwd = c(NA, NA, 2), bty = "n", cex = 0.8)
    n_eval <- sapply(seq_len(n_dim), function(d) nrow(x$group[[d]]))
    n_ret <- sapply(seq_len(n_dim), function(d) length(x$selected_group[[d]]))
    counts <- rbind(evaluated = n_eval, retained = n_ret)
    colnames(counts) <- seq_len(n_dim)
    bar_pos <- barplot(counts, beside = TRUE, col = c("grey60", "steelblue"), ylim = c(0, 
        max(n_eval) * 1.2), xlab = "Model dimension (number of predictors)", ylab = "Number of models", 
        main = "Evaluated vs. retained models")
    text(bar_pos, counts, labels = counts, pos = 3, cex = 0.8)
    legend("topright", legend = c("evaluated", "retained"), fill = c("grey60", "steelblue"), 
        bty = "n", cex = 0.8)
    invisible(x)
}
