from fastapi import APIRouter, HTTPException, Depends
from models.planner_models import PlannerInput, ChatInput
from services.calculator_service import CalculatorService
from services.ai_service import AIService
from services.export_service import ExportService
from core.supabase_client import supabase
import uuid

router = APIRouter(prefix="/api/planner", tags=["Business Planner"])

calc_service = CalculatorService()
ai_service = AIService()
export_service = ExportService()

@router.post("/generate")
def generate_business_plan(input_data: PlannerInput):
    try:
        # 1. Run Calculations
        calculated_data = calc_service.calculate_plan(input_data)
        
        # 2. Generate AI Report
        ai_report = ai_service.generate_business_report(input_data.dict(), calculated_data)
        
        full_plan = {
            "inputs": input_data.dict(),
            "calculations": calculated_data,
            "ai_report": ai_report
        }
        
        # 3. Generate PDF & Excel — isolated try/except so export failures
        #    never prevent the plan from being returned to the user.
        pdf_url = ""
        excel_url = ""
        try:
            pdf_url = export_service.generate_pdf(full_plan)
        except Exception as pdf_err:
            print(f"[WARNING] PDF generation failed (non-critical): {pdf_err}")
        try:
            excel_url = export_service.generate_excel(full_plan)
        except Exception as xls_err:
            print(f"[WARNING] Excel generation failed (non-critical): {xls_err}")
        
        full_plan["export_urls"] = {
            "pdf": pdf_url,
            "excel": excel_url
        }

        # 4. Save to DB (Supabase)
        plan_id = str(uuid.uuid4())
        try:
            supabase.table("business_plans").insert({
                "id": plan_id,
                "user_id": input_data.user_id,
                "plan_name": f"{input_data.farm_type} Plan - {input_data.bird_count} Birds",
                "farm_type": input_data.farm_type,
                "bird_count": input_data.bird_count,
                "state": input_data.state,
                "district": input_data.district,
                "total_investment": calculated_data["costs"]["total_investment"],
                "expected_revenue": calculated_data["financials"]["expected_revenue"],
                "expected_profit": calculated_data["financials"]["expected_profit"],
                "roi_percentage": calculated_data["financials"]["roi_percentage"],
                "break_even_months": calculated_data["financials"]["break_even_months"],
                "full_plan_json": full_plan
            }).execute()
        except Exception as db_err:
            print(f"[WARNING] Failed to save plan to DB (non-critical): {db_err}")

        return {
            "status": "success",
            "plan_id": plan_id,
            "data": full_plan
        }
    except Exception as e:
        print(f"[ERROR] generate_business_plan fatal: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.post("/chat")
def chat_advisor(input_data: ChatInput):
    try:
        # fetch plan context if plan_id provided
        context = ""
        if input_data.plan_id:
            try:
                res = supabase.table("business_plans").select("full_plan_json").eq("id", input_data.plan_id).execute()
                if res.data:
                    context = str(res.data[0]["full_plan_json"])
            except Exception:
                pass
                
        # Get AI Response
        ai_response = ai_service.chat_advisor(
            message=input_data.message,
            history=[h.dict() for h in input_data.history],
            context=context
        )
        
        # Save to Chat History
        try:
            supabase.table("chat_history").insert({
                "user_id": input_data.user_id,
                "plan_id": input_data.plan_id,
                "message": input_data.message,
                "role": "user"
            }).execute()
            
            supabase.table("chat_history").insert({
                "user_id": input_data.user_id,
                "plan_id": input_data.plan_id,
                "message": ai_response,
                "role": "ai"
            }).execute()
        except Exception as e:
            print(f"Failed to save chat history: {e}")

        return {"response": ai_response}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/history/{user_id}")
def get_plan_history(user_id: str):
    try:
        res = supabase.table("business_plans").select("id, plan_name, farm_type, bird_count, expected_profit, created_at").eq("user_id", user_id).order("created_at", desc=True).execute()
        return {"status": "success", "history": res.data}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/{plan_id}")
def get_plan(plan_id: str):
    try:
        res = supabase.table("business_plans").select("*").eq("id", plan_id).execute()
        if not res.data:
            raise HTTPException(status_code=404, detail="Plan not found")
        return {"status": "success", "data": res.data[0]}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

