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
are things that always have to be true no matter what data you give it

stopping behavior
It stops when it encounters an error


