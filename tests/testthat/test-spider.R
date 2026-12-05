test_that("SPIDER invariants and regression tests pass", {
set.seed(123)

X_test <- matrix(rnorm(500), nrow = 100)

y_test <- 3 * X_test[, 1] +
          2 * X_test[, 3] +
          rnorm(100)

result <- spider(
  y = y_test,
  X = X_test,
  p_max = 3,
  q = 0.6
)

result
 

# Simulated data: 200 observations, 8 predictors
# True model uses V1, V3, and V6 only

set.seed(42)
n <- 200
p <- 8
 
X_sim <- matrix(rnorm(n * p), nrow = n)
colnames(X_sim) <- paste0("V", 1:p)
 
y_sim <- 4 * X_sim[, 1] +
  2 * X_sim[, 3] -
  3 * X_sim[, 6] +
  rnorm(n)
 
fit_sim <- spider(
  y     = y_sim,
  X     = X_sim,
  p_max = 4,
  q     = 0.5,
  m     = 5,
  seed  = 2026
)
 
summary(fit_sim)

# Basic checks

stopifnot(
  inherits(fit_sim, "spider"),
  fit_sim$last_dim >= 1,
  all(c(1, 3, 6) %in% fit_sim$id_screening)   # true predictors pass screening
)
 

# Invariants for every fully screened dimension

for (d in seq_len(fit_sim$last_dim)) {
  g <- fit_sim$group[[d]]
  stopifnot(
    ncol(g) == d,                                    # right model size
    anyDuplicated(g) == 0,                           # no duplicate models
    all(apply(g, 1, function(r) !is.unsorted(r))),   # canonical (sorted)
    length(fit_sim$criteria[[d]]) == nrow(g)         # scores aligned
  )
  if (d >= 2) {
    stopifnot(
      nrow(g) <= 5,                                  # m cap respected
      all(g %in% fit_sim$id_screening)               # only pool predictors
    )
  }
}

# Reproducibility: same seed gives an identical result

fit_sim2 <- spider(y_sim, X_sim, p_max = 4, q = 0.5, m = 5, seed = 2026)
stopifnot(identical(fit_sim, fit_sim2))
 


#using fit_sim data from above

# group[[d]] has exactly d columns------
# criteria[[d]] has one value per row of group[[d]]------

for (d in seq_len(fit_sim$last_dim)) {
  stopifnot(
    ncol(fit_sim$group[[d]]) == d,
    length(fit_sim$criteria[[d]]) == nrow(fit_sim$group[[d]])
  )
}
cat("Column-count and alignment checks passed\n")

# every stored predictor row is strictly increasing--------------

for (d in seq_along(fit_sim$group)) {
  g <- fit_sim$group[[d]]
  if (is.null(g)) next
  for (i in seq_len(nrow(g))) {
    r <- g[i, ]
    stopifnot(all(diff(r) > 0))
  }
} 
cat("Strictly increasing check passed\n")

# no duplicate model rows occur within a dimension-------------

n_checked <- 0

for (d in seq_along(fit_sim$group)) {
  g <- fit_sim$group[[d]]
  if (is.null(g)) next
  stopifnot(anyDuplicated(g) == 0)
  n_checked <- n_checked + 1
}

cat("No duplicate rows in", n_checked, "dimensions\n")

# selected_group[[d]] contains valid row indices---------------

n_checked <- 0

for (d in seq_along(fit_sim$group)) {
  g   <- fit_sim$group[[d]]
  sel <- fit_sim$selected_group[[d]]

  if (is.null(g)) {
    stopifnot(is.null(sel))            # no models means no selections
    next
  }

  # A dimension that was stored but not screened ("no valid candidates")
  # leaves selected_group[[d]] as NULL, so there is nothing to check
  if (is.null(sel)) next

  stopifnot(
    is.numeric(sel),
    !anyNA(sel),
    all(sel == floor(sel)),            # whole numbers
    all(sel >= 1),
    all(sel <= nrow(g)),               # no row beyond the matrix
    anyDuplicated(sel) == 0            # no row selected twice
  )
  n_checked <- n_checked + 1
}

cat("selected_group indices valid in", n_checked, "dimensions\n")

# selected scores satisfy the recorded threshold---------

n_checked <- 0

for (d in seq_along(fit_sim$group)) {
  s   <- fit_sim$criteria[[d]]
  sel <- fit_sim$selected_group[[d]]
  thr <- fit_sim$thresholds[d]

  if (is.null(sel)) next                 # not screened: nothing to check

  if (length(sel) > 0) {
    stopifnot(
      !is.na(thr),
      all(is.finite(s[sel])),            # no failed model was retained
      all(s[sel] <= thr)                 # every retained score is at or below the cutoff
    )
  }

  # Every valid model that was NOT retained must be above the cutoff
  dropped <- setdiff(seq_along(s), sel)
  dropped <- dropped[is.finite(s[dropped])]
  stopifnot(all(s[dropped] > thr))

  n_checked <- n_checked + 1
}

cat("Threshold check passed in", n_checked, "dimensions\n")

# every dimension-(d) model has a retained dimension-(d-1) parent--------

n_checked <- 0

for (d in seq_along(fit_sim$group)) {
  if (d == 1) next                           # singletons have no parents
  g <- fit_sim$group[[d]]
  if (is.null(g)) next                       # unused slot after an early stop

  # Retained models from the previous dimension
  prev_sel <- fit_sim$selected_group[[d - 1]]
  stopifnot(!is.null(prev_sel), length(prev_sel) > 0)
  prev <- fit_sim$group[[d - 1]][prev_sel, , drop = FALSE]

  parent_keys <- vapply(
    seq_len(nrow(prev)),
    function(i) paste(prev[i, ], collapse = "-"),
    character(1)
  )

  # Every model needs at least one retained parent
  for (i in seq_len(nrow(g))) {
    r <- g[i, ]
    sub_keys <- vapply(
      seq_along(r),
      function(j) paste(r[-j], collapse = "-"),
      character(1)
    )
    stopifnot(any(sub_keys %in% parent_keys))
  }
  n_checked <- n_checked + 1
}

cat("Parent check passed in", n_checked, "dimensions\n")

# identical seeds reproduce the same evaluated subsets--------

set.seed(42)
X_rep <- matrix(rnorm(200 * 8), nrow = 200)
colnames(X_rep) <- paste0("V", 1:8)
y_rep <- 4 * X_rep[, 1] + 2 * X_rep[, 3] - 3 * X_rep[, 6] + rnorm(200)

# q = 1 keeps every valid model, so the pool is large and the cap (m = 5) triggers
run <- function(seed) {
  spider(y_rep, X_rep, p_max = 4, q = 1, m = 5, seed = seed)
}

# 1. Same seed, same evaluated subsets
fit_a <- run(2026)
set.seed(999); invisible(runif(10))   # disturb the global random state on purpose
fit_b <- run(2026)

stopifnot(
  identical(fit_a$group, fit_b$group),
  identical(fit_a$criteria, fit_b$criteria),
  identical(fit_a$selected_group, fit_b$selected_group)
)

# 2. The cap really was used, so the test isn't trivially passing
stopifnot(nrow(fit_a$group[[2]]) == 5)

# 3. Different seed, different subsets
fit_c <- run(1)
stopifnot(!identical(fit_a$group, fit_c$group))

# 4. No cap means no randomness, so every seed gives the same subsets
nc_1 <- spider(y_rep, X_rep, p_max = 3, q = 0.5, m = NULL, seed = 1)
nc_2 <- spider(y_rep, X_rep, p_max = 3, q = 0.5, m = NULL, seed = 2)
stopifnot(identical(nc_1$group, nc_2$group))

cat("Reproducibility checks passed\n")

# different seeds affect only steps at which random sampling is required---------

# fit_a (seed 2026) and fit_c (seed 1) from above use the cap m = 5:
# the singleton step has no randomness, so dimension 1 and the screening
# pool are identical; only the sampled dimensions differ
stopifnot(
  identical(fit_a$group[[1]], fit_c$group[[1]]),
  identical(fit_a$criteria[[1]], fit_c$criteria[[1]]),
  identical(fit_a$id_screening, fit_c$id_screening),
  !identical(fit_a$group[[2]], fit_c$group[[2]])
)
cat("Seed only affects sampled dimensions\n")

# spider() must not change the user's own random-number stream
set.seed(77); u1 <- runif(3)
set.seed(77); invisible(spider(y_sim, X_sim, p_max = 3, q = 0.5, m = 4)); u2 <- runif(3)
stopifnot(identical(u1, u2))
cat("Global random state untouched\n")

# the function handles a single candidate row without dropping matrix dimensions--------

fit_m1 <- spider(y_sim, X_sim, p_max = 3, q = 1, m = 1)
stopifnot(
  is.matrix(fit_m1$group[[2]]),
  identical(dim(fit_m1$group[[2]]), c(1L, 2L)),
  length(fit_m1$criteria[[2]]) == 1
)

# only two predictors -> exactly one dimension-2 candidate, no cap needed
fit_two <- spider(y_sim, X_sim[, 1:2], p_max = 2, q = 1)
stopifnot(identical(dim(fit_two$group[[2]]), c(1L, 2L)))
cat("Single-row checks passed\n")

# invalid p_max, q, m, or incompatible X and y produce informative errors----

expect_err <- function(expr, pattern) {
  msg <- tryCatch({ expr; NA_character_ }, error = conditionMessage)
  if (is.na(msg) || !grepl(pattern, msg)) {
    stop("expected an error matching '", pattern, "', got: ", msg)
  }
  cat("  error as expected:", msg, "\n")
}
expect_err(spider(y_sim, X_sim, p_max = 0,   q = 0.5), "p_max")
expect_err(spider(y_sim, X_sim, p_max = 2.5, q = 0.5), "p_max")
expect_err(spider(y_sim, X_sim, p_max = 9,   q = 0.5), "p_max")
expect_err(spider(y_sim, X_sim, p_max = 2,   q = 1.5), "q must")
expect_err(spider(y_sim, X_sim, p_max = 2,   q = c(0.2, 0.4)), "q must")
expect_err(spider(y_sim, X_sim, p_max = 2,   q = 0.5, m = 0), "m must")
expect_err(spider(y_sim, X_sim, p_max = 2,   q = 0.5, m = 2.5), "m must")
expect_err(spider(y_sim[-1], X_sim, p_max = 2, q = 0.5), "rows in X")
expect_err(spider(y_sim, as.data.frame(X_sim), p_max = 2, q = 0.5), "numeric matrix")

# tied criterion values follow the documented retention rule-----
# rule: a model is retained when criterion <= threshold, so ties at the
# threshold are all kept

set.seed(4)
x_tie <- rnorm(80)
X_tie <- cbind(x_tie, x_tie, matrix(rnorm(80 * 3), 80, 3))  # columns 1 and 2 identical
y_tie <- 2 * x_tie + rnorm(80)
fit_tie <- spider(y_tie, X_tie, p_max = 1, q = 0)            # threshold = minimum
stopifnot(
  fit_tie$criteria[[1]][1] == fit_tie$criteria[[1]][2],      # a real tie
  identical(sort(fit_tie$selected_group[[1]]), c(1L, 2L))    # both kept
)
cat("Tie rule check passed\n")

# a failed or nonfinite candidate fit follows a documented policy without corrupting alignment.-----

# Criterion that fails only for models containing both V1 and V3
fail_pair <- function(model) {
  nm <- names(coef(model))
  if (any(grepl("V1", nm)) && any(grepl("V3", nm))) NA_real_ else AIC(model)
}

fit_fail <- spider(y_sim, X_sim, p_max = 3, q = 1, m = NULL,
                   eval_func = fail_pair)

for (d in 2:3) {
  g <- fit_fail$group[[d]]
  s <- fit_fail$criteria[[d]]

  # 1. One score per row
  stopifnot(length(s) == nrow(g))

  # 2. Inf appears in exactly the rows that contain both predictor 1 and 3
  has_both <- apply(g, 1, function(r) all(c(1, 3) %in% r))
  stopifnot(identical(is.infinite(s), has_both))

  # 3. Failed models were not retained
  stopifnot(!any(has_both[fit_fail$selected_group[[d]]]))

  # 4. A finite score belongs to its own row (recompute one directly)
  k <- which(!has_both)[1]
  direct <- AIC(glm(y_sim ~ X_sim[, g[k, ], drop = FALSE]))
  stopifnot(isTRUE(all.equal(s[k], direct)))
}

# The failures really happened, so the test isn't passing trivially
stopifnot(any(is.infinite(fit_fail$criteria[[2]])))

cat("Alignment with failed fits passed\n")

stopifnot(
  any(is.finite(result$criteria[[1]])),
  isTRUE(all.equal(result$criteria[[1]][1], AIC(glm(y_test ~ X_test[, 1]))))
)
cat("Bug regression test passed\n")
fit_rv <- spider_rashomon(y_sim, X_sim, p_max = 4, q = 0.5, m = 6, delta = 3, seed = 5)
fit_bv <- spider(y_sim, X_sim, p_max = 4, q = 0.5, m = 6, seed = 5)

# same screening and the same dimension-2 candidates as the baseline
stopifnot(identical(fit_rv$id_screening, fit_bv$id_screening),
          identical(unname(fit_rv$group[[2]]), unname(fit_bv$group[[2]])))

for (d in seq_len(fit_rv$meta$last_dim)) {
  g <- fit_rv$group[[d]]; s <- fit_rv$criteria[[d]]; sel <- fit_rv$selected_group[[d]]
  stopifnot(ncol(g) == d, length(s) == nrow(g), anyDuplicated(g) == 0,
            all(s[sel] <= fit_rv$thresholds[d]))
  if (d >= 2) {
    # threshold formula and retained set follow the tolerance rule
    stopifnot(all.equal(fit_rv$thresholds[d], min(s[is.finite(s)]) + 3),
              identical(sel, which(is.finite(s) & s <= min(s[is.finite(s)]) + 3)))
  }
}
expect_err(spider_rashomon(y_sim, X_sim, 3, 0.5, delta = -1), "delta")
cat("Variant checks passed\n")
  expect_true(TRUE)
})
