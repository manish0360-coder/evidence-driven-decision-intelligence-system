"""
Loan Approval Intelligence — prediction prototype.

Single prediction mechanism reused by the notebook and (optionally) the
Streamlit app. It loads the trained scikit-learn Pipeline saved in ``models/``
and assembles a full feature row from the four prototype inputs; all
preprocessing (imputation, scaling, encoding) lives inside the loaded Pipeline.
"""
from __future__ import annotations

import json
from pathlib import Path

import joblib
import pandas as pd

PROJECT_ROOT = Path(__file__).resolve().parents[1]
MODELS_DIR = PROJECT_ROOT / "models"

_model = None
_metadata = None


def _load():
    """Lazy-load and cache the model + metadata on first use."""
    global _model, _metadata
    if _model is None:
        _model = joblib.load(MODELS_DIR / "best_model.pkl")
        with open(MODELS_DIR / "model_metadata.json", encoding="utf-8") as fh:
            _metadata = json.load(fh)
    return _model, _metadata


def predict_loan_status(total_income, loan_amount, credit_history, property_area):
    """Predict loan approval from the four key applicant inputs.

    Parameters
    ----------
    total_income : float
        Household income (ApplicantIncome + CoapplicantIncome).
    loan_amount : float
        Requested loan amount, in thousands.
    credit_history : int
        1 = meets the credit guideline, 0 = does not.
    property_area : str
        One of 'Urban', 'Semiurban', 'Rural'.

    Returns
    -------
    dict
        {'decision': 'Approved'|'Not Approved', 'probability': float,
         'threshold': float}
    """
    model, meta = _load()
    defaults = meta["inference_defaults"]
    threshold = meta.get("decision_threshold", 0.5)

    row = {
        "ApplicantIncome": float(total_income),
        "CoapplicantIncome": float(defaults["CoapplicantIncome"]),
        "LoanAmount": float(loan_amount),
        "Loan_Amount_Term": float(defaults["Loan_Amount_Term"]),
        "TotalIncome": float(total_income),
        "LoanToIncomeRatio": float(loan_amount) / (float(total_income) + 1.0),
        "Gender": defaults["Gender"],
        "Married": defaults["Married"],
        "Dependents": defaults["Dependents"],
        "Education": defaults["Education"],
        "Self_Employed": defaults["Self_Employed"],
        "Property_Area": property_area,
        "Credit_History": float(credit_history),
    }
    X = pd.DataFrame([row])
    probability = float(model.predict_proba(X)[0, 1])  # P(approved)
    decision = "Approved" if probability >= threshold else "Not Approved"
    return {"decision": decision,
            "probability": round(probability, 4),
            "threshold": threshold}
