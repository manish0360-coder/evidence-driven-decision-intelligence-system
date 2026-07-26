"""
Loan Approval Intelligence — Streamlit prototype.

A thin UI over ``src.predict.predict_loan_status`` so a loan officer can enter the
four key inputs and get an approval recommendation with probability. All model
logic lives in ``src/predict.py`` — this file only handles the interface.

Run from the project root:
    streamlit run app/app.py
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

import streamlit as st

# Make the project root importable so `src` resolves regardless of cwd
PROJECT_ROOT = Path(__file__).resolve().parents[1]
sys.path.append(str(PROJECT_ROOT))

from src.predict import predict_loan_status  # noqa: E402


@st.cache_data
def load_metadata() -> dict:
    with open(PROJECT_ROOT / "models" / "model_metadata.json", encoding="utf-8") as fh:
        return json.load(fh)


st.set_page_config(page_title="Loan Approval Intelligence", page_icon="🏦")

st.title("🏦 Loan Approval Intelligence")
st.caption(
    "Decision-support triage for loan review. Predicts loan **approval** "
    "(not repayment) and returns a recommendation with confidence."
)

meta = load_metadata()
with st.sidebar:
    st.header("Model")
    st.write(f"**{meta['best_model']}**")
    st.metric("Recall (not-approved)", meta["metrics"]["Recall(N)"])
    st.metric("F1 (not-approved)", meta["metrics"]["F1(N)"])
    st.caption(f"Decision threshold: {meta['decision_threshold']}")

st.subheader("Applicant details")
col1, col2 = st.columns(2)
with col1:
    total_income = st.number_input(
        "Total household income", min_value=0, value=5000, step=250,
        help="Applicant + co-applicant monthly income.")
    loan_amount = st.number_input(
        "Loan amount (in thousands)", min_value=1, value=120, step=10)
with col2:
    credit_history = st.selectbox(
        "Credit history", options=[1, 0],
        format_func=lambda v: "Meets guideline (1)" if v == 1 else "Does not meet (0)")
    property_area = st.selectbox("Property area", ["Urban", "Semiurban", "Rural"])

if st.button("Predict", type="primary"):
    result = predict_loan_status(
        total_income=total_income,
        loan_amount=loan_amount,
        credit_history=credit_history,
        property_area=property_area,
    )
    probability_pct = result["probability"] * 100
    if result["decision"] == "Approved":
        st.success(f"✅ {result['decision']} — probability {probability_pct:.1f}%")
    else:
        st.error(f"❌ {result['decision']} — probability {probability_pct:.1f}%")
    st.progress(min(max(result["probability"], 0.0), 1.0))
    st.caption(
        f"Decision uses a {result['threshold']} probability threshold. "
        "Borderline cases (≈40–60%) should go to manual review."
    )
