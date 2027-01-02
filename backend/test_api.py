import os
import sys
from pathlib import Path

# 1. Force DEMO_MODE=1 BEFORE importing main/marketplace so Firebase & Cloudinary stay offline
os.environ["DEMO_MODE"] = "1"
os.environ["PAYMENT_SIGNING_SECRET"] = "test-suite-hmac-signing-secret-32chars"

# Allow running `pytest` from either the repo root or inside `backend/`
BACKEND_DIR = Path(__file__).resolve().parent
if str(BACKEND_DIR) not in sys.path:
    sys.path.insert(0, str(BACKEND_DIR))

import pytest
from fastapi.testclient import TestClient

import main
import marketplace
import chat_history

client = TestClient(main.app)


@pytest.fixture(autouse=True)
def reset_demo_state():
    """Reset in-memory demo collections and rate-limit buckets before every test."""
    for bucket in marketplace.demo_store.values():
        bucket.clear()
    if hasattr(main, "_rate_buckets"):
        main._rate_buckets.clear()
    chat_history.demo_chat_sessions.clear()
    chat_history._chat_rate_buckets.clear()
    yield


def _create_sample_listing(provider_type: str = "doctor", price: str = "500") -> dict:
    resp = client.post(
        "/api/providers/listings",
        json={
            "providerType": provider_type,
            "title": "Cardiology Consultation" if provider_type == "doctor" else "ICU Ambulance Dispatch",
            "description": "Automated QA test listing",
            "price": price,
            "active": True,
        },
    )
    assert resp.status_code == 201, resp.text
    return resp.json()


def _create_sample_order(listing: dict, order_type: str = "appointment", tampered_amount: str = "0") -> dict:
    resp = client.post(
        "/api/orders",
        json={
            "type": order_type,
            "serviceId": listing["id"],
            "amount": tampered_amount,  # Deliberately send wrong amount to test server price lock
            "patientName": "QA Patient",
            "patientPhone": "9876543210",
            "notes": "Automated test order",
        },
    )
    assert resp.status_code == 201, resp.text
    return resp.json()


# 1. Health Endpoint
def test_health_check():
    resp = client.get("/health")
    assert resp.status_code == 200
    assert resp.json() == {"status": "ok"}


# 2. Server-Side Price Lock & 95/5 Settlement Split
def test_server_side_price_lock():
    listing = _create_sample_listing(provider_type="doctor", price="500")
    order = _create_sample_order(listing, order_type="appointment", tampered_amount="1")

    # Backend must ignore the client's "1" and lock to the listing's "500"
    assert order["amount"] == "500"
    assert order["platformFee"] == 25.0       # 5% platform fee
    assert order["providerPayout"] == 475.0   # 95% provider payout
    assert order["paymentStatus"] == "unpaid"


# 3. Emergency Ambulance 0% Commission Rule
def test_ambulance_zero_commission():
    listing = _create_sample_listing(provider_type="ambulance_owner", price="1200")
    order = _create_sample_order(listing, order_type="ambulance", tampered_amount="0")

    assert order["amount"] == "1200"
    assert order["platformFee"] == 0.0
    assert order["providerPayout"] == 1200.0

    init_resp = client.post(f"/api/orders/{order['id']}/payment/initiate", json={"method": "cod"})
    assert init_resp.status_code == 201
    init_data = init_resp.json()
    assert init_data["isZeroCommissionEmergency"] is True
    assert init_data["platformFee"] == 0.0


# 4. HMAC-SHA256 Payment Verification (Tamper Reject, Simulated Failure, Valid Success)
def test_hmac_payment_verification():
    listing = _create_sample_listing(provider_type="pharmacy", price="400")
    order = _create_sample_order(listing, order_type="medicine", tampered_amount="400")
    order_id = order["id"]

    # Step A: Initiate payment
    init_resp = client.post(f"/api/orders/{order_id}/payment/initiate", json={"method": "upi"})
    assert init_resp.status_code == 201
    init_data = init_resp.json()
    payment_order_id = init_data["paymentOrderId"]
    valid_sig = init_data["signature"]

    # Step B: Tampered signature MUST be rejected (400)
    bad_sig_resp = client.post(
        f"/api/orders/{order_id}/payment/verify",
        json={
            "paymentOrderId": payment_order_id,
            "signature": "forged_signature_12345",
            "method": "upi",
            "payerRef": "hacker@upi",
        },
    )
    assert bad_sig_resp.status_code == 400
    assert "signature" in bad_sig_resp.json()["detail"].lower()

    # Step C: Simulated failure MUST return 402 and mark order failed
    fail_resp = client.post(
        f"/api/orders/{order_id}/payment/verify",
        json={
            "paymentOrderId": payment_order_id,
            "signature": valid_sig,
            "method": "upi",
            "payerRef": "demo@oksbi",
            "simulateFailure": True,
        },
    )
    assert fail_resp.status_code == 402

    # Step D: Valid signature succeeds and mints MTX transaction ID
    ok_resp = client.post(
        f"/api/orders/{order_id}/payment/verify",
        json={
            "paymentOrderId": payment_order_id,
            "signature": valid_sig,
            "method": "upi",
            "payerRef": "demo@oksbi",
            "simulateFailure": False,
        },
    )
    assert ok_resp.status_code == 200
    paid_order = ok_resp.json()
    assert paid_order["paymentStatus"] == "paid"
    assert paid_order["transactionId"].startswith("MTX-")
    assert paid_order["paidAt"] is not None


# 5. Auto-Refund When Cancelling a Paid Order
def test_auto_refund_on_cancel():
    listing = _create_sample_listing(provider_type="doctor", price="600")
    order = _create_sample_order(listing, order_type="appointment", tampered_amount="600")
    order_id = order["id"]

    init_data = client.post(f"/api/orders/{order_id}/payment/initiate", json={"method": "card"}).json()
    verify_resp = client.post(
        f"/api/orders/{order_id}/payment/verify",
        json={
            "paymentOrderId": init_data["paymentOrderId"],
            "signature": init_data["signature"],
            "method": "card",
            "payerRef": "4242",
        },
    )
    assert verify_resp.status_code == 200
    assert verify_resp.json()["paymentStatus"] == "paid"

    # Cancel the paid order -> must flip to refunded with RFND-... ID
    cancel_resp = client.patch(f"/api/orders/{order_id}/cancel")
    assert cancel_resp.status_code == 200
    cancelled = cancel_resp.json()
    assert cancelled["status"] == "cancelled"
    assert cancelled["paymentStatus"] == "refunded"
    assert cancelled["refundId"].startswith("RFND-")
    assert cancelled["refundedAt"] is not None


# 6. Automatic KYC Document Purge Immediately Upon Admin Verification
def test_kyc_auto_purge_on_verify():
    # Submit provider onboarding profile
    profile_resp = client.post(
        "/api/providers/me",
        json={
            "providerType": "doctor",
            "displayName": "Dr. Sen Clinic",
            "phone": "9876543210",
            "address": "Salt Lake, Kolkata",
            "licenseNumber": "WBMC-99881",
        },
    )
    assert profile_resp.status_code == 201
    provider_id = profile_resp.json()["id"]

    # Upload dummy KYC image
    kyc_resp = client.post(
        "/api/providers/me/kyc",
        files={"file": ("medical_license.png", b"\x89PNG\r\n\x1a\nfake-kyc-bytes", "image/png")},
    )
    assert kyc_resp.status_code == 201
    assert kyc_resp.json()["hasKycDocument"] is True
    assert kyc_resp.json()["kycStatus"] == "uploaded"

    # Admin verifies provider -> KYC file must be wiped automatically
    verify_resp = client.post(f"/api/admin/providers/{provider_id}/verify")
    assert verify_resp.status_code == 200
    verified = verify_resp.json()
    assert verified["status"] == "verified"
    assert verified["hasKycDocument"] is False
    assert verified["kycDocumentUrl"] is None
    assert verified["kycStatus"] == "verified_and_purged"
    assert verified["kycPurgedAt"] is not None

    # Attempting to fetch KYC link afterward must return 404 (purged)
    fetch_kyc = client.get(f"/api/providers/{provider_id}/kyc")
    assert fetch_kyc.status_code == 404
    assert "purged" in fetch_kyc.json()["detail"].lower()

    # Audit log must record the verification + purge
    logs = client.get("/api/admin/audit-logs").json()
    assert any(
        log["action"] == "VERIFY_PROVIDER" and "auto-purged" in log["details"].lower()
        for log in logs
    )


# 7. Rate Limiting (429 Too Many Requests on 6th call to /analyze-prescription)
def test_rate_limit_429_on_analyze_prescription():
    headers = {"Authorization": "Bearer qa-test-token-unique-rate-limit-0001"}

    # Sending a .txt file triggers the 400 content-type guard AFTER rate_limit runs,
    # so this tests the 5/min limiter without ever calling the live Gemini API.
    for i in range(5):
        resp = client.post(
            "/analyze-prescription",
            data={"medicine_name": "Paracetamol"},
            files={"file": ("dummy.txt", b"not an image", "text/plain")},
            headers=headers,
        )
        assert resp.status_code != 429, f"Rate limit triggered too early on request #{i + 1}"

    # 6th request within 60s MUST return 429 with Retry-After header
    sixth = client.post(
        "/analyze-prescription",
        data={"medicine_name": "Paracetamol"},
        files={"file": ("dummy.txt", b"not an image", "text/plain")},
        headers=headers,
    )
    assert sixth.status_code == 429
    assert "Retry-After" in sixth.headers
    assert "too many requests" in sixth.json()["detail"].lower()


# 8. Admin Safeguard: Cannot Ban or Delete Own Account
def test_admin_cannot_ban_or_delete_self():
    ban_resp = client.post("/api/admin/users/demo-user/ban", json={"reason": "Self ban test"})
    assert ban_resp.status_code == 400

    del_resp = client.delete("/api/admin/users/demo-user")
    assert del_resp.status_code == 400

# 9. AI Chat History: Create Session, Follow-Up Persistence, List & Delete
def test_ai_chat_history_lifecycle():
    # First message auto-creates a session
    first = client.post("/api/chat/send", json={"message": "Burn first aid on hand"})
    assert first.status_code == 200
    data1 = first.json()
    session_id = data1["sessionId"]
    assert data1["title"] == "Burn first aid on hand"
    assert data1["messageCount"] == 2

    # Follow-up message appends to the same session
    second = client.post(
        "/api/chat/send",
        json={"sessionId": session_id, "message": "There is a small blister"},
    )
    assert second.status_code == 200
    assert second.json()["messageCount"] == 4

    # Listing sessions returns summary
    sessions = client.get("/api/chat/sessions").json()
    assert len(sessions) == 1
    assert sessions[0]["id"] == session_id
    assert sessions[0]["messageCount"] == 4

    # Fetching full session returns all 4 messages
    full = client.get(f"/api/chat/sessions/{session_id}").json()
    assert len(full["messages"]) == 4

    # Deleting session removes it cleanly
    delete_resp = client.delete(f"/api/chat/sessions/{session_id}")
    assert delete_resp.status_code == 200
    assert client.get(f"/api/chat/sessions/{session_id}").status_code == 404