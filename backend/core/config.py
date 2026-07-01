from pydantic_settings import BaseSettings
import os
from dotenv import load_dotenv

# Load env variables from .env file
load_dotenv()

class Settings(BaseSettings):
    PROJECT_NAME: str = "Poultry Business Planner"
    SUPABASE_URL: str = os.getenv("SUPABASE_URL", "")
    SUPABASE_KEY: str = os.getenv("SUPABASE_KEY", "")
    SUPABASE_SERVICE_ROLE_KEY: str = os.getenv("SUPABASE_SERVICE_ROLE_KEY", "")
    GEMINI_API_KEY: str = os.getenv("GEMINI_API_KEY", "")
    RAZORPAY_KEY_ID: str = os.getenv("RAZORPAY_KEY_ID", "")
    RAZORPAY_KEY_SECRET: str = os.getenv("RAZORPAY_KEY_SECRET", "")

    class Config:
        case_sensitive = True

settings = Settings()

# STARTUP VALIDATION
required_keys = {
    "SUPABASE_URL": settings.SUPABASE_URL,
    "SUPABASE_SERVICE_ROLE_KEY": settings.SUPABASE_SERVICE_ROLE_KEY,
    "RAZORPAY_KEY_ID": settings.RAZORPAY_KEY_ID,
    "RAZORPAY_KEY_SECRET": settings.RAZORPAY_KEY_SECRET,
}

missing_keys = [k for k, v in required_keys.items() if not v or v.strip() == ""]
if missing_keys:
    raise ValueError(f"CRITICAL STARTUP ERROR: Missing required environment variables: {', '.join(missing_keys)}")
