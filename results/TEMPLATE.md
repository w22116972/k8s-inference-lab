# <experiment>: <one-line question>

## Question
What is compared and what you expect.

## Fixed conditions
| | |
|---|---|
| Model and revision | |
| GPU / instance / capacity type | |
| vLLM image, driver, AMI | |
| Engine parameters | |
| Workload (input/output lengths, dataset, prompts) | |
| Load model (max concurrency or request rate) | |
| Warm-up, repeats | |

## Variable
The one parameter that changed, and its values.

## Results
Paste the `benchmarks/summarize.py` table (median, min–max across repeats).

## Conclusion
Is the difference larger than repeat-to-repeat variation? What improved, what got worse?

## Cost (if applicable)
GPU-only USD per 1M output tokens at the SLO point. Price source and date. What is excluded.

## Limitations
Workloads not tested, repeatability, anything unusual during the run.

## Raw data
`results/raw/<date>-<experiment>/`
