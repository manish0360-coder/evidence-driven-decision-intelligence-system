# Model Card — Loan Approval Classifier

## Model details

- **Task:** Binary classification — predict `Loan_Status` (Y = approved, N = not approved).
- **Selected model:** Logistic Regression (`class_weight="balanced"`, `max_iter=1000`),
  wrapped in a scikit-learn Pipeline with the preprocessing transformer.
- **Artifact:** `models/best_model.pkl` (full Pipeline) + `models/model_metadata.json`.
- **Framework:** scikit-learn. **Reproducibility:** `random_state = 42` throughout.
- **Compared against:** Decision Tree and Random Forest (same Pipeline and split).

## Intended use

- **Intended:** decision support for a bank's manual loan-review triage — flag
  likely approvals for fast-tracking and route risky/borderline applications to a
  human reviewer.
- **Not intended:** as a sole automated approve/deny authority, for credit-scoring
  of individuals in production without governance, or as a predictor of loan
  **repayment/default** (the label is approval, not repayment).

## Training data

- Kaggle "Loan Prediction Problem" training set: 614 rows, 13 columns.
- Target balance: 68.7% approved / 31.3% not approved.
- Stratified 80/20 split (491 train / 123 test); all fitting on training data only.

## Features

- **Numeric (median-imputed, scaled):** ApplicantIncome, CoapplicantIncome,
  LoanAmount, Loan_Amount_Term, TotalIncome*, LoanToIncomeRatio*.
- **Categorical (most-frequent-imputed, one-hot):** Gender, Married, Dependents,
  Education, Self_Employed, Property_Area, Credit_History.
- *Derived features. All imputation/encoding is fit on the training split inside
  the Pipeline (no leakage). 13 raw features → 23 model inputs.

## Evaluation

Metrics reported for the **"N" (not-approved)** class — the costly class — on the
held-out test set (n = 123).

| Model | Accuracy | Precision (N) | Recall (N) | F1 (N) |
|---|---:|---:|---:|---:|
| **Logistic Regression** (selected) | 0.837 | 0.725 | 0.763 | **0.744** |
| Random Forest | 0.854 | 0.857 | 0.632 | 0.727 |
| Decision Tree | 0.756 | 0.583 | 0.737 | 0.651 |

**Selection rationale.** Ranked by F1(N). Random Forest has higher accuracy and
precision but lower Recall(N) (0.632) — it misses more risky applicants. Logistic
Regression gives the best balance on the costly class and is more interpretable.

**Confusion matrix (Logistic Regression, test):**

```
                 Predicted N   Predicted Y
Actual N  (38)        29             9      → catches 76.3% of not-approved
Actual Y  (85)        11            74
```

**Decision threshold behavior** (P(approved) cutoff; lower = stricter → more "N"):

| Threshold | Recall (N) | Precision (N) | Approvals |
|---:|---:|---:|---:|
| 0.30 | 0.58 | 0.96 | 100 |
| 0.40 | 0.66 | 0.93 | 96 |
| **0.50** | **0.76** | **0.72** | 83 |
| 0.60 | 0.87 | 0.54 | 62 |
| 0.70 | 0.92 | 0.42 | 39 |

The default 0.50 is stored in metadata and applied at inference; it can be tuned
to the bank's risk appetite without retraining.

## Quantitative caveat — feature importance

Random Forest impurity importance ranks continuous features highest
(LoanToIncomeRatio 0.13, ApplicantIncome/TotalIncome/LoanAmount ≈ 0.12) above the
two Credit_History one-hot columns (0.108 + 0.096). This reflects the well-known
bias of impurity-based importance toward high-cardinality/continuous features, not
that credit history is unimportant: summed, Credit_History is ~0.20 (the largest
single contribution), and the SQL approval rates (79.6% vs 7.9%), the 0.56
correlation with approval, and the prototype's credit-history flip are the more
reliable evidence of its decisive role. Permutation importance would give a fairer
ranking (future work).

## Ethical considerations & limitations

- The dataset includes `Gender` and `Married`; using them risks encoding
  demographic bias. They are retained here for assignment scope, but a production
  system should assess fairness and likely exclude protected attributes.
- Small dataset (614 rows); results are indicative, not production-grade.
- Approval ≠ repayment; do not interpret predictions as default risk.

## Maintenance

Retrain on refreshed data via the notebook; the Pipeline re-fits preprocessing on
the new training split. Metrics, threshold, features, and inference defaults are
versioned in `models/model_metadata.json`.
