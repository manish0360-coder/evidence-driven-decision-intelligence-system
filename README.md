# Evidence-Driven Decision Intelligence System
### Loan Approval Intelligence for Bank Manual-Review Triage

Predict whether a loan application will be approved, and turn that prediction
into an actionable recommendation for a loan officer. The machine learning model
is one component inside an end-to-end decision workflow: SQL business analysis →
data cleaning → EDA → feature engineering → three models → a saved, deployable
prediction service.

> **Scope note.** The target `Loan_Status` is an **approval** decision (Y/N), not
> an observed repayment/default outcome. This system predicts approval / risk
> triage, and that limitation is stated openly throughout.

---

## 1. Problem statement

A bank wants to speed up and standardize manual loan review. Given an applicant's
income, credit history, and loan details, predict `Loan_Status` (approved vs not)
so low-risk applications can be fast-tracked and risky ones routed to a human.
Because approving a risky applicant is the costly error, the project optimizes and
reports **Recall / F1 on the "N" (not-approved) class**, not accuracy.

## 2. Dataset

- **Name:** Loan Prediction Problem Dataset (Kaggle)
- **Link:** https://www.kaggle.com/datasets/altruistdelhite04/loan-prediction-problem-dataset
- **Size:** 614 rows × 13 columns (`data/train_u6lujuX_CVtuZ9i.csv`)
- **Target:** `Loan_Status` (Y = approved, N = not approved); class balance 68.7% / 31.3%

## 3. Tools & libraries

Python (pandas, NumPy, scikit-learn, seaborn, matplotlib, joblib), Jupyter,
MySQL 8 (SQL analysis layer), and optionally Streamlit for the prototype UI.

## 4. SQL analysis (`sql/loan_analysis.sql`, MySQL)

Five business questions plus a data sanity check: (1) approval outcome by
education, (2) average applicant income by approval outcome, (3) application
volume by property area, (4) **approval rate by credit history**, and (5)
applicants earning above the overall average (**subquery**). Key result: approval
rate is 79.6% for `Credit_History = 1` versus 7.9% for `0`.

## 5. EDA highlights (`notebooks/loan_approval_analysis.ipynb`)

- **Class imbalance** ~2.2 : 1 → evaluation leads with Recall/F1 on the "N" class.
- **Credit history dominates approval** (79.6% vs 7.9%; correlation with approval 0.56).
- **Income barely separates approval** — approved vs rejected medians ≈ 3,812 vs 3,834.
- **Loan amount is right-skewed** (skew ≈ 2.7) → median imputation.
- **Location matters modestly** — Semiurban 76.8% > Urban 65.8% > Rural 61.5%.

## 6. Feature engineering

- Missing values handled **inside the training Pipeline** (fit on train only — no leakage).
- Encoding: target and binary fields to 0/1; `Property_Area`, `Education`,
  `Dependents`, etc. one-hot encoded; numeric fields median-imputed and scaled.
- **Derived features:** `TotalIncome = ApplicantIncome + CoapplicantIncome` and
  `LoanToIncomeRatio = LoanAmount / (TotalIncome + 1)` — a core lending-risk signal.

## 7. Models & comparison

Three classifiers trained through one shared preprocessing Pipeline, all with
`class_weight="balanced"`, evaluated on a stratified 20% hold-out (test n = 123).
Metrics are for the **"N" (not-approved) class**.

| Model | Accuracy | Precision (N) | Recall (N) | F1 (N) |
|---|---:|---:|---:|---:|
| **Logistic Regression** ★ | 0.837 | 0.725 | 0.763 | **0.744** |
| Random Forest | 0.854 | 0.857 | 0.632 | 0.727 |
| Decision Tree | 0.756 | 0.583 | 0.737 | 0.651 |

## 8. Final model & why

**Logistic Regression** is selected on **F1(N) = 0.744**. Random Forest posts
higher accuracy (0.854) and precision (0.857) but lower **Recall(N) = 0.632**,
meaning it lets more risky applicants through — the expensive mistake here.
Logistic Regression catches 29 of 38 not-approved applicants on the test set
(Recall 0.763), the best balance on the costly class. It is also simpler and more
interpretable. Saved as `models/best_model.pkl` (full scikit-learn Pipeline).

## 9. Business insights & recommendation

1. **Credit history is decisive.** Approval is 79.6% with a valid credit history
   vs 7.9% without; it correlates 0.56 with approval, and the prototype flips from
   Approved (p = 0.79) to Not Approved (p = 0.06) on credit history alone.
2. **Income does not separate approvals** — near-identical distributions.
3. **Location has a modest effect** (Semiurban highest).

*Note on model internals:* Random Forest impurity importance ranks the continuous
income/ratio features highest — a known bias toward high-cardinality features.
Credit_History (split across two one-hot columns) sums to ~0.20, the largest
single contribution; the SQL and correlation evidence above are the more reliable
signal of its importance.

**Recommendation.** Two-tier review: fast-track applicants with a valid credit
history and low loan-to-income ratio; route no/poor-credit-history applicants and
borderline predictions (probability ≈ 0.4–0.6) to manual review. Stop
over-weighting raw income.

## 10. How to run

```bash
# 1. Create and activate a virtual environment
python -m venv .venv
.venv\Scripts\activate            # Windows  (macOS/Linux: source .venv/bin/activate)

# 2. Install dependencies
pip install -r requirements.txt

# 3. Run the analysis notebook
jupyter notebook notebooks/loan_approval_analysis.ipynb

# 4. Use the trained model directly
python -c "from src.predict import predict_loan_status; print(predict_loan_status(5000, 120, 1, 'Semiurban'))"
```

The SQL layer runs against a MySQL database `evidence_driven_decision_system`
with a `loan_data` table loaded from the dataset; execute `sql/loan_analysis.sql`
in MySQL Workbench.

## 11. Project structure

```
data/         raw Kaggle CSVs
sql/          loan_analysis.sql — 5 MySQL business questions + sanity check
notebooks/    loan_approval_analysis.ipynb — end-to-end analysis & modeling
src/          predict.py — the single prediction mechanism (notebook + app reuse)
models/       best_model.pkl + model_metadata.json
docs/         ARCHITECTURE.md, MODEL_CARD.md
app/          optional Streamlit prototype
requirements.txt · .gitignore · README.md
```

## 12. Limitations & future work

**Limitations.** Approval is not repayment; `Credit_History` is near-deterministic
of approval and behaves like a business rule; the dataset is small (614 rows); the
prototype fills non-provided fields with training-set defaults.

**Future work.** Add probability calibration and a tuned decision threshold; a
Streamlit UI over `predict.py`; cross-validated model selection; SHAP explanations;
and, given true repayment labels, reframe as genuine default prediction.

## Author

Manish Kumar — Evidence-Driven Decision Intelligence System (Capstone 4).
Demo video:[(https://drive.google.com/file/d/1U6YYKGcFTsupUvXa_LuXPZhon8l6sQ0n/view?usp=sharing)].
