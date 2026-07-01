from fastapi import Depends, HTTPException, Header
from core.supabase_client import supabase
from typing import Optional

def get_current_user(authorization: Optional[str] = Header(None)) -> str:
    """
    Validates the JWT token with Supabase and returns the user's ID.
    Raises 401 Unauthorized if invalid or missing.
    """
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(status_code=401, detail="Missing or invalid Authorization header")
    
    token = authorization.split("Bearer ")[1]
    
    try:
        # get_user() securely validates the JWT and ensures it hasn't expired
        # or been revoked on the Supabase Auth server.
        user_resp = supabase.auth.get_user(token)
        if not user_resp or not user_resp.user:
            raise HTTPException(status_code=401, detail="Invalid token")
        return user_resp.user.id
    except Exception as e:
        raise HTTPException(status_code=401, detail=f"Authentication failed: {str(e)}")
