# Architecture — Evidence-Driven Decision Intelligence System

Loan approval intelligence for a bank's manual-review process. The machine
learning model is one component inside an end-to-end decision workflow that runs
from raw application data to a human-readable recommendation.

> **Framing note.** The target `Loan_Status` is an **approval** decision (Y/N),
> not an observed repayment/default outcome. This system predicts *approval /
> risk-triage*, and that limitation is stated openly throughout.

## 1. Business objective

Reduce manual review time and inconsistency by auto-triaging low-risk approvals
and flagging borderline / risky applications for human review, while minimizing
costly wrong approvals. Because a missed not-approved applicant is the expensive
error, evaluation leads with **Recall / F1 on the "N" (not-approved) class**, not
accuracy.

## 2. Decision flow

```
Application → data validation → cleaning → feature engineering
  → preprocessing (impute + scale + encode, fit on train only)
  → model P(approve) → threshold policy → {Approve, Send to Review} + probability
```

## 3. Repository layout

```
data/         raw Kaggle CSVs (train/test)
sql/          loan_analysis.sql — 5 business questions (MySQL)
notebooks/    loan_approval_analysis.ipynb — the end-to-end analysis + modeling
src/          predict.py — the single prediction mechanism (notebook + app reuse)
models/       best_model.pkl + model_metadata.json
docs/         ARCHITECTURE.md, MODEL_CARD.md
app/          optional Streamlit prototype
```

## 4. Data flow & leakage control

Raw CSV (614 rows) → structural cleaning (lossless) → row-wise derived features
(`TotalIncome`, `LoanToIncomeRatio`) → **stratified** 80/20 split → a
`ColumnTransformer` (median-impute + scale numeric; most-frequent-impute +
one-hot categorical) that is **fit on the training split only**. Imputation and
scaling live inside the Pipeline, so no test-set statistics leak into training.

## 5. Modeling

Three classifiers trained through the same preprocessing Pipeline via one shared
evaluation function (no duplicated metric code): Logistic Regression (baseline),
Decision Tree, and Random Forest, all with `class_weight="balanced"` to handle
the ~69/31 class imbalance through weighting rather than resampling. The best
model is selected on **F1(N)** (Recall(N) tie-break) and persisted as a full
scikit-learn Pipeline.

## 6. Prediction prototype

`src/predict.py` exposes `predict_loan_status(total_income, loan_amount,
credit_history, property_area)`. It loads the saved Pipeline and assembles a full
feature row, filling fields not provided by the four inputs from training-set
defaults stored in `model_metadata.json`. The same function backs the optional
Streamlit app — one prediction path, not two. The decision threshold is stored in
metadata and applied at inference, so risk policy is configurable without
retraining.

## 7. Key design decisions & trade-offs

- **Persist a full Pipeline (not a bare estimator).** Eliminates train/serve
  skew and duplicated preprocessing. Trade-off: the artifact carries the
  transformer, which is exactly what we want.
- **Imputation inside the Pipeline, not eager on the full frame.** Prevents
  leakage; costs a little more care in ordering.
- **`class_weight="balanced"` over SMOTE.** Simpler, leak-safe, and sufficient
  for this size; trades a little accuracy for better minority recall.
- **One notebook + a small `src` module.** Reproducible and readable; avoids
  over-engineering into a framework.

## 8. Limitations

Approval is not repayment; `Credit_History` is near-deterministic of approval and
behaves like a business rule; the dataset is small (614 rows) and its cleaned
MySQL subset (489 rows) differs from the raw CSV used for modeling. These are
documented rather than hidden.
