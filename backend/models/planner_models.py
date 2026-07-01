from pydantic import BaseModel, Field
from typing import Optional, List, Dict, Any

class PlannerInput(BaseModel):
    user_id: str
    farm_type: str = Field(..., description="Broiler, Layer, Kadaknath, etc.")
    shed_type: str = "Non-AC"
    bird_count: int = Field(..., gt=0)
    state: str
    district: str
    land_area_sqft: Optional[float] = None
    budget: Optional[float] = None
    experience_level: str = "Beginner"
    target_market: str = "Both"
    electricity_available: bool = True
    water_available: bool = True

class ChatMessage(BaseModel):
    role: str
    content: str

class ChatInput(BaseModel):
    user_id: str
    plan_id: Optional[str] = None
    message: str
    history: List[ChatMessage] = []
