# Spider Design

##Explanation of Algorithm
The spider algorithm takes a series of inputs and proceeds through a series of conditional statements to establish and grow candidate models for a linear regression analysis.  The models are scored using AIC, or Akaike Information Criterion.  

The algorithm begins by validating user inputs (y, X, p_max, q, m, family) to make sure they match certain criterion before proceeding.  It next pre-allocates storage objects that will be used in the list of returned objects once the package has been run.  Afterward, it creates a sub-function or helper function to evaluate models as they are grown by dimension.  It then begins with model evaluation using the helper function to first evaluate singleton models, then growing models one dimension at a time and evaluating which models to keep at each level. This is done with quantile-based predictor screening. Finally, it sorts models and removes duplicate models.

The algorithm then looks to see if the number of candidate models has exceeded the preset cap, m.  If there are more than m candidate models, it samples from the pool of models without replacement, fits them and scores them, and retains the ones that are below the dimension threshold. After this step, the algorithm checks to see if the number of dimensions is less than the max number of predictors set by the user.  If it is less, the algorithm returns a spider class object.  If the number of dimensions is not less than the max number of predictors, it returns to adding screened predictors to candidate models at dimension d-1.

## Data Structures
The algorithm involves matrices, vectors, scalars, and lists.  Specficially:
y must be a numeric vector
X must be a numeric matrix
p_max must be an integer scalar greater than or equal to 1 and must be greater than the number of columns in X
m must be a positive integer

The output of the algorithm is a list.


## Invariants
1.  The number of columns in the matrix of candidate models must equal the set number of dimensions.
2.  The number of values in the criteria vector must equal the number of models.
3.  The scores of each new predictor row only increase.
4.  There are no duplicate models.
5.  The row indices for the retained models are all valid.
6.  The model scores of the retained models are all at or above the threshold.
7.  Each retained model has a parent model with one less predictor.
8.  When the same seed is used more than once, it generates the same subsets of models.
9.  Changes in seed only changes steps dependent on random sampling.
10. The Spider function does not drop matrix properties when working with a single model/row.
11. Appropriate error messages are given for invalid function inputs.
12. Where ties are present, both models are retained.
13. Failed or nonfinite model fits are recorded without mis-matching scores with models.


## Stopping Behavior
The algorithm reports appropriate error messages to alert the user of issues such as invalid inputs.  Stop messages are also saved to the algorithms output to alert the user of the reason for the model stopping, such as no candidates or no parents.  The output of the algorithm includes the appropriate stop reason.



