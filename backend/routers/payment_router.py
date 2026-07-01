import logging
import uuid
import time
from typing import Optional
from fastapi import APIRouter, HTTPException, Depends, status, Request
from pydantic import BaseModel
from core.auth import get_current_user
from services.payment_service import (
    create_order, 
    process_payment, 
    get_subscription_status, 
    get_billing_history, 
    generate_invoice_pdf,
    has_active_lifetime_subscription
)

logger = logging.getLogger("payment_router")
logger.setLevel(logging.INFO)

router = APIRouter(prefix="/api/payments", tags=["Payments"])

# Simple In-Memory Rate Limiter (Token Bucket per User/IP)
RATE_LIMITS = {}
def rate_limit_check(user_id: str, limit: int = 5, window: int = 60):
    current_time = time.time()
    if user_id not in RATE_LIMITS:
        RATE_LIMITS[user_id] = []
    
    # Filter out old requests
    RATE_LIMITS[user_id] = [t for t in RATE_LIMITS[user_id] if current_time - t < window]
    
    if len(RATE_LIMITS[user_id]) >= limit:
        raise HTTPException(status_code=status.HTTP_429_TOO_MANY_REQUESTS, detail="Rate limit exceeded. Please try again later.")
    
    RATE_LIMITS[user_id].append(current_time)

# Dependency to inject Correlation ID
def get_correlation_id(request: Request):
    return request.headers.get("X-Correlation-ID", uuid.uuid4().hex)

class OrderRequest(BaseModel):
    amount: int

class VerifyRequest(BaseModel):
    order_id: str
    payment_id: str
    signature: str
    amount: int

@router.get("/health")
def health_check():
    """ Graceful Health Check """
    return {"status": "ok", "service": "payment_service"}

@router.post("/create-order")
def create_payment_order(req: OrderRequest, user_id: str = Depends(get_current_user), correlation_id: str = Depends(get_correlation_id)):
    """ Creates a Razorpay order """
    rate_limit_check(user_id, limit=3, window=60) # 3 orders per minute max
    logger.info(f"Order creation requested by user: {user_id} for amount: {req.amount}", extra={'correlation_id': correlation_id})
    
    # Check if user already has an active lifetime subscription
    if has_active_lifetime_subscription(user_id, correlation_id):
        logger.warning(f"Order creation blocked. User {user_id} already has an active lifetime subscription.", extra={'correlation_id': correlation_id})
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT, 
            detail="You already have an active Poultry AI Pro Lifetime subscription."
        )
        
    try:
        receipt_id = f"rcpt_{uuid.uuid4().hex[:8]}"
        order = create_order(req.amount, receipt_id, correlation_id)
        logger.info(f"Order successfully created for user {user_id}: {order['id']}", extra={'correlation_id': correlation_id})
        return {"status": "success", "order": order}
    except HTTPException as he:
        raise he
    except Exception as e:
        logger.error(f"Failed to create order for user {user_id}: {str(e)}", extra={'correlation_id': correlation_id})
        raise HTTPException(status_code=status.HTTP_500_INTERNAL_SERVER_ERROR, detail="Order creation failed")

@router.post("/verify-payment")
def verify_payment_signature(req: VerifyRequest, user_id: str = Depends(get_current_user), correlation_id: str = Depends(get_correlation_id)):
    """ Verifies the Razorpay payment signature and activates the subscription. """
    rate_limit_check(user_id, limit=5, window=60) # 5 verifications per minute max
    logger.info(f"Payment verification requested by user: {user_id} for payment_id: {req.payment_id}", extra={'correlation_id': correlation_id})
    return process_payment(user_id, req.order_id, req.payment_id, req.signature, req.amount, correlation_id)

@router.get("/subscription-status")
def subscription_status(user_id: str = Depends(get_current_user), correlation_id: str = Depends(get_correlation_id)):
    """ Returns the active subscription for the authenticated user. """
    logger.info(f"Subscription status requested by user: {user_id}", extra={'correlation_id': correlation_id})
    sub = get_subscription_status(user_id, correlation_id)
    return {"status": "success", "subscription": sub}

@router.get("/billing-history")
def billing_history(user_id: str = Depends(get_current_user), correlation_id: str = Depends(get_correlation_id)):
    """ Returns the billing history for the authenticated user. """
    logger.info(f"Billing history requested by user: {user_id}", extra={'correlation_id': correlation_id})
    history = get_billing_history(user_id, correlation_id)
    return {"status": "success", "history": history}

@router.get("/download-invoice")
def download_invoice(payment_id: str, user_id: str = Depends(get_current_user), correlation_id: str = Depends(get_correlation_id)):
    """ Generates and downloads the PDF invoice for a given payment. """
    rate_limit_check(user_id, limit=10, window=60) # 10 downloads per minute max
    logger.info(f"Invoice download requested by user: {user_id} for payment_id: {payment_id}", extra={'correlation_id': correlation_id})
    return generate_invoice_pdf(payment_id, user_id, correlation_id)
