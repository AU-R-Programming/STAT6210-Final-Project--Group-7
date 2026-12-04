# SPIDER: Dimension-by-Dimension Model Search

SPIDER is a heuristic for finding good regression models without fitting every possible subset of predictors. It searches one model size (dimension) at a time. At each size it keeps only the best-scoring models and grows those into the next size. It is written in R and returns an S3 object of class `"spider"`.

**Course:** STAT 6210
**Team:** Final Project Group 7

## Requirements

- R, using base packages only (`stats`, `graphics`, `grDevices`). No additional packages are needed.

## Quick start

```r
source("Final Project.R")

# Simulated data: the true model uses V1, V3, and V6 only
set.seed(42)
n <- 200
p <- 8
X <- matrix(rnorm(n * p), nrow = n)
colnames(X) <- paste0("V", 1:p)
y <- 4 * X[, 1] + 2 * X[, 3] - 3 * X[, 6] + rnorm(n)

fit <- spider(y = y, X = X, p_max = 4, q = 0.5, m = 5, seed = 2026)

summary(fit)          # settings, screening result, per-dimension table, best model
plot(fit)             # criterion values by dimension; evaluated vs. retained counts
extract_models(fit)   # tidy table of every evaluated model
```

## Arguments

| Argument | Description | Default |
|---|---|---|
| `y` | Numeric response vector (at least 2 observations, all finite) | none |
| `X` | Numeric predictor matrix, one column per predictor, all finite | none |
| `p_max` | Largest model size to search; a whole number from 1 to `ncol(X)` | none |
| `q` | Quantile (0 to 1) used for both screening and retention | none |
| `m` | Cap on the number of candidate models per dimension; `NULL` means no cap | `NULL` |
| `family` | `"gaussian"`, `"binomial"`, `"poisson"`, `"Gamma"`, or `"inverse.gaussian"` | `"gaussian"` |
| `eval_func` | Function applied to each fitted model to get its criterion value (**lower is better**) | `AIC` |
| `seed` | Non-negative integer seed for the random sampling used by the cap | `123` |
| `quantile_type` | Quantile algorithm, an integer from 1 to 9 (see `?quantile`) | `1` |

Inputs are validated before any model is fit. A bad argument stops the function with an error message that names the argument and says what is wrong. Some families also check `y`: binomial needs only 0 and 1, Poisson needs non-negative whole numbers, and Gamma and inverse Gaussian need strictly positive values.

## How the search works

1. **Validate inputs.**
2. **Evaluate every singleton model** (one predictor each) with `glm()` and `eval_func`.
3. **Screen predictors.** Predictors whose singleton score is at or below the empirical q-quantile of the finite singleton scores form the *screening pool*. The pool is set once and does not change for the rest of the search.
4. **Grow.** Each retained model of size d-1 is extended by every pool predictor it does not already contain.
5. **Canonicalize and deduplicate.** Each predictor set is sorted into increasing order, and duplicate sets are removed *before* the cap is applied.
6. **Cap.** If more than `m` distinct candidates exist, `m` of them are sampled at random without replacement. If `m` is `NULL`, or there are `m` or fewer candidates, all are kept.
7. **Evaluate** every stored candidate.
8. **Retain** the models at or below the q-quantile of that dimension's finite scores. Retained models become the parents for the next dimension.
9. **Stop** at `p_max`, or earlier for one of the reasons listed below.

## What `spider()` returns

An object of class `"spider"`, which is a list with these elements:

| Element | Contents |
|---|---|
| `group` | List with one slot per dimension. Each slot is a matrix with one model per row, holding the sorted column indices of `X`. |
| `criteria` | List by dimension. Element `k` is the score of row `k` of `group[[d]]`. |
| `selected_group` | List by dimension. The row numbers of `group[[d]]` that were retained. |
| `thresholds` | The q-quantile cutoff used in each dimension (`NA` where no cutoff was computed). |
| `id_screening` | Column indices of the predictors in the screening pool. |
| `stop_reason` | Why the search ended (see below). |
| `last_dim` | The last dimension that was fully scored and screened. It is 0 if every singleton model failed. |
| `warnings` | Messages logged from failed or warning-producing fits. |
| `q`, `m`, `p_max`, `family`, `quantile_type`, `seed` | The settings used for the run. |
| `predictor_names` | `colnames(X)`, or `NULL` if `X` had no column names. |

Slots after the last dimension reached are left empty (`NULL`). If a dimension stops with `"no valid candidates"`, its `group` and `criteria` are stored, but its `selected_group` is `NULL` and its threshold is `NA`.

## Methods and functions

| Function | Purpose |
|---|---|
| `summary.spider` | Computes the settings, screening result, per-dimension table (candidates, retained, threshold, best model and score), and the overall best model. Returns an object of class `"summary.spider"`. |
| `print.summary.spider` | Prints the summary. If no valid model was found, it says so instead of reporting a best model. |
| `plot.spider` | Two plots: criterion values by dimension (retained and dropped models, with the q-quantile cutoff), and the number of evaluated vs. retained models by dimension. By default, R waits for Enter between the two plots in an interactive session; use `ask = FALSE` to turn that off. |
| `extract_models` | Returns a tidy table with one row per evaluated model: `dimension`, `predictors`, `criterion`, `selected`, and `model_key`. |

In `summary.spider` and `extract_models`, predictors are labelled with the column names of `X`. If `X` has no names, or any name is missing or empty, the labels `X1`, `X2`, ... are used instead.

The `model_key` is the model's sorted column indices joined with dashes, for example `"1-3-6"`. Because the indices are sorted, each predictor set has exactly one key.

## Stop reasons

| `stop_reason` | Meaning |
|---|---|
| `"reached p_max"` | Every requested dimension was built and screened. |
| `"no valid models"` | Every singleton model failed, so there was nothing to screen. |
| `"no parents"` | No retained models were available to grow. This is a safety net. With the current guard it cannot occur, because the loop is skipped when the screening pool is empty. |
| `"no candidates"` | Every parent already contains every predictor in the pool, so no larger model can be built. The search cannot go beyond the size of the screening pool. |
| `"no valid candidates"` | Every candidate in a dimension failed. |

## Design decisions and policies

- **Failed fits.** A fit counts as failed if `glm()` raises an error, the model does not converge, or the criterion is not a single finite number. A failed model gets the score `Inf`, its message is added to `warnings`, and it is never retained. It stays in `group` and `criteria`, so row `k` of `group[[d]]` and element `k` of `criteria[[d]]` always describe the same model.
- **Warnings from `glm()`.** A warning does not discard the model. The warning text is added to `warnings`, the warning is suppressed, and the fit is scored normally. If the model also did not converge, it is treated as a failure.
- **Ties.** All models tied at the cutoff are retained, because retention uses "at or below." This means the number retained can be larger than the share `q` suggests. When choosing a best model, the first minimum wins, so a tie between dimensions goes to the smaller model.
- **Random sampling.** The cap is the only random step. `spider()` calls `set.seed(seed)`, so the same inputs and seed give identical results. This also resets the caller's random-number state.
- **Lower is better.** Screening and retention keep models at or *below* the cutoff, so `eval_func` must return a value where smaller means better, as AIC and BIC do.
- **Predictor names.** Names are stored as given. Fallback labels (`X1`, `X2`, ...) are created only when summaries and tables are produced.

## Limitations

- SPIDER is a heuristic. It does not guarantee finding the best model overall.
- A predictor that is weak on its own but useful in combination is removed at screening and cannot come back.
- The `m` cap samples at random, so it can drop promising candidates. Models that were never evaluated cannot become parents.
- The search only adds predictors. It never removes them.
- The search cannot grow past the number of predictors in the screening pool.
- Only the five listed `glm` families are supported.

## Testing

The checks below use simulated data and cover the main requirements. Each one can be rerun on a normal run, a run with `m = 1`, and a run where every model fails.

- **Input validation:** invalid `p_max`, `q`, `m`, or mismatched `X` and `y` stop with an informative message.
- **Structure of stored models:** `group[[d]]` is a matrix with exactly `d` columns, every row is strictly increasing, and no row is duplicated within a dimension.
- **Alignment:** `criteria[[d]]` has one value per row of `group[[d]]`, including when some models fail.
- **Selection:** `selected_group[[d]]` holds valid row numbers, and the retained scores satisfy the recorded threshold.
- **Parents:** every model of size d has a retained parent of size d-1.
- **Reproducibility:** the same seed gives the same evaluated subsets, and a different seed gives different samples when the cap is used.
- **Edge cases:** a single candidate row stays a matrix (`m = 1`), and a run where every singleton fails ends cleanly with `last_dim = 0` and `stop_reason = "no valid models"`.
