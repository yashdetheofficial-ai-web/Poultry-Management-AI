import os
import logging
import uuid
# pyrefly: ignore [missing-import]
import razorpay
from fastapi import HTTPException, status, Request
from fastapi.responses import StreamingResponse
from io import BytesIO
from reportlab.lib.pagesizes import letter
from reportlab.pdfgen import canvas
from core.supabase_client import supabase_admin

# Structured Logging with Correlation ID support
class CorrelationFilter(logging.Filter):
    def filter(self, record):
        if not hasattr(record, 'correlation_id'):
            record.correlation_id = getattr(logging.currentframe(), 'f_locals', {}).get('correlation_id', 'SYSTEM')
        return True

logger = logging.getLogger("payment_service")
logger.setLevel(logging.INFO)
handler = logging.StreamHandler()
handler.setFormatter(logging.Formatter('%(asctime)s - [%(levelname)s] - trace_id=%(correlation_id)s - %(message)s'))
handler.addFilter(CorrelationFilter())
if not logger.handlers:
    logger.addHandler(handler)

RAZORPAY_KEY_ID = os.getenv("RAZORPAY_KEY_ID", "")
RAZORPAY_KEY_SECRET = os.getenv("RAZORPAY_KEY_SECRET", "")

try:
    client = razorpay.Client(auth=(RAZORPAY_KEY_ID, RAZORPAY_KEY_SECRET))
except Exception:
    client = None

def has_active_lifetime_subscription(user_id: str, correlation_id: str = "SYSTEM") -> bool:
    try:
        sub_exists = supabase_admin.table("subscriptions").select("id").eq("user_id", user_id).eq("status", "active").execute()
        return len(sub_exists.data) > 0
    except Exception as e:
        logger.error(f"Error checking active subscription for {user_id}: {str(e)}", extra={'correlation_id': correlation_id})
        raise HTTPException(status_code=status.HTTP_503_SERVICE_UNAVAILABLE, detail="Supabase connection failed")

def create_order(amount_in_inr: int, receipt_id: str, correlation_id: str = "SYSTEM") -> dict:
    try:
        data = {
            "amount": amount_in_inr * 100,
            "currency": "INR",
            "receipt": receipt_id,
            "payment_capture": 1
        }
        order = client.order.create(data=data)
        return order
    except Exception as e:
        logger.error(f"Razorpay order creation failed: {str(e)}", extra={'correlation_id': correlation_id})
        raise HTTPException(status_code=status.HTTP_502_BAD_GATEWAY, detail=f"Razorpay Gateway Error: {str(e)}")

def process_payment(user_id: str, order_id: str, payment_id: str, signature: str, amount: int, correlation_id: str = "SYSTEM"):
    try:
        # 1. Verify Signature locally (no external network call needed, safe from downtime)
        params_dict = {
            'razorpay_order_id': order_id,
            'razorpay_payment_id': payment_id,
            'razorpay_signature': signature
        }
        client.utility.verify_payment_signature(params_dict)
        logger.info(f"Signature verified for payment: {payment_id}", extra={'correlation_id': correlation_id})
        
        # 2. Database-first Transaction via RPC (Atomic constraints guarantee safety)
        invoice_url = f"/api/payments/download-invoice?payment_id={payment_id}"
        
        rpc_payload = {
            "p_user_id": user_id,
            "p_order_id": order_id,
            "p_payment_id": payment_id,
            "p_signature": signature,
            "p_amount": amount,
            "p_gateway": "razorpay",
            "p_invoice_url": invoice_url
        }
        
        rpc_res = supabase_admin.rpc("process_payment_transaction", rpc_payload).execute()
        logger.info(f"Atomic transaction completed successfully for {payment_id}", extra={'correlation_id': correlation_id})

        return {"status": "success", "message": "Subscription activated successfully.", "data": rpc_res.data}
        
    except razorpay.errors.SignatureVerificationError:
        logger.error(f"Invalid signature for payment: {payment_id}", extra={'correlation_id': correlation_id})
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Invalid signature")
    except Exception as e:
        error_msg = str(e)
        logger.error(f"Payment processing transaction failed for {payment_id}: {error_msg}", extra={'correlation_id': correlation_id})
        if 'Database Constraint Violation' in error_msg or 'duplicate key' in error_msg.lower() or 'unique_violation' in error_msg.lower():
            raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Payment already processed (Constraint Violation).")
        raise HTTPException(status_code=status.HTTP_500_INTERNAL_SERVER_ERROR, detail="Atomic transaction failed")

def get_subscription_status(user_id: str, correlation_id: str = "SYSTEM"):
    try:
        res = supabase_admin.table("subscriptions").select("*").eq("user_id", user_id).eq("status", "active").execute()
        if res.data and len(res.data) > 0:
            return res.data[0]
        return None
    except Exception as e:
        logger.error(f"Error fetching subscription for {user_id}: {str(e)}", extra={'correlation_id': correlation_id})
        raise HTTPException(status_code=status.HTTP_503_SERVICE_UNAVAILABLE, detail="Database downtime")

def get_billing_history(user_id: str, correlation_id: str = "SYSTEM"):
    try:
        res = supabase_admin.table("billing_history").select("*").eq("user_id", user_id).order("created_at", desc=True).execute()
        return res.data
    except Exception as e:
        logger.error(f"Error fetching billing history for {user_id}: {str(e)}", extra={'correlation_id': correlation_id})
        raise HTTPException(status_code=status.HTTP_503_SERVICE_UNAVAILABLE, detail="Database downtime")

def generate_invoice_pdf(payment_id: str, authenticated_user_id: str, correlation_id: str = "SYSTEM") -> StreamingResponse:
    try:
        # Fetch payment
        payment_res = supabase_admin.table("payments").select("*").eq("payment_id", payment_id).execute()
        if not payment_res.data:
            logger.warning(f"Invoice requested for unknown payment: {payment_id}", extra={'correlation_id': correlation_id})
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Payment not found")
        payment = payment_res.data[0]
        
        # Verify Ownership
        if payment.get("user_id") != authenticated_user_id:
            logger.warning(f"Unauthorized invoice access attempt by {authenticated_user_id} for payment {payment_id}", extra={'correlation_id': correlation_id})
            raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Not authorized to download this invoice")
        
        # Verify Billing History Ownership (double check)
        bill_res = supabase_admin.table("billing_history").select("*").eq("payment_id", payment_id).execute()
        if not bill_res.data or bill_res.data[0].get("user_id") != authenticated_user_id:
            logger.warning(f"Unauthorized or missing billing history access by {authenticated_user_id} for {payment_id}", extra={'correlation_id': correlation_id})
            raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Not authorized to download this invoice")

        # Create PDF
        buffer = BytesIO()
        c = canvas.Canvas(buffer, pagesize=letter)
        width, height = letter
        
        c.setFont("Helvetica-Bold", 24)
        c.drawString(50, height - 50, "INVOICE")
        c.setFont("Helvetica", 12)
        c.drawString(400, height - 50, f"Invoice #: INV-{payment_id[:8].upper()}")
        c.drawString(400, height - 70, f"Date: {payment.get('created_at', '')[:10]}")
        c.setFont("Helvetica-Bold", 14)
        c.drawString(50, height - 220, "Payment Details:")
        c.setFont("Helvetica", 12)
        c.drawString(50, height - 240, f"Plan: Poultry AI Pro (Lifetime Access)")
        c.drawString(50, height - 260, f"Razorpay Order ID: {payment.get('order_id')}")
        c.drawString(50, height - 280, f"Razorpay Payment ID: {payment_id}")
        c.setFont("Helvetica-Bold", 16)
        c.drawString(50, height - 340, f"Total Amount Paid: INR {payment.get('amount')}.00")
        
        c.showPage()
        c.save()
        
        buffer.seek(0)
        logger.info(f"Invoice generated successfully for {payment_id} by {authenticated_user_id}", extra={'correlation_id': correlation_id})
        return StreamingResponse(buffer, media_type="application/pdf", headers={"Content-Disposition": f"attachment; filename=invoice_{payment_id}.pdf"})

    except HTTPException as he:
        raise he
    except Exception as e:
        logger.error(f"Error generating invoice for {payment_id}: {str(e)}", extra={'correlation_id': correlation_id})
        raise HTTPException(status_code=status.HTTP_500_INTERNAL_SERVER_ERROR, detail="Error generating invoice")
