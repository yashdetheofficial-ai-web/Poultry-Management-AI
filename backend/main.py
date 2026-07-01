from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from routers.planner_router import router as planner_router
from routers.payment_router import router as payment_router

app = FastAPI(title="Flock AI Tracker Backend")

# Enable CORS for Flutter web/mobile testing
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(planner_router)
app.include_router(payment_router)

@app.get("/")
def read_root():
    return {"message": "Welcome to Flock AI Tracker API"}

@app.get("/api/dashboard")
def get_dashboard_data():
    """
    Returns soft-coded dynamic data for the Flutter Dashboard
    """
    return {
        "farm_name": "DETHE PATIL FARMING",
        "active_batch": "ALPHA-01",
        "batch_arrival": "2026-06-15",
        "arrival_time": "08:30 AM",
        "starting_birds": 10500,
        "current_birds": 10480,
        "supplier": "Venkateshwara Hatcheries",
        "est_fcr": 1.45,
        "mortality_percentage": 0.19,
        "mortality_count": 20
    }
