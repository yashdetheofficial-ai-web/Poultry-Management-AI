import requests
import json
import uuid

BASE_URL = "http://127.0.0.1:8000/api/planner"

def run_audit():
    print("==================================================")
    print("STARTING E2E AUDIT TEST")
    print("==================================================")
    
    user_id = str(uuid.uuid4())
    
    # 1. Generate Plan
    print("\n[1/4] Generating Business Plan...")
    payload = {
        "user_id": user_id,
        "farm_type": "Broiler",
        "bird_count": 5000,
        "state": "Maharashtra",
        "district": "Pune",
        "budget": 2000000.0,
        "land_area": 1.0
    }
    
    response = requests.post(f"{BASE_URL}/generate", json=payload)
    if response.status_code != 200:
        print(f"FAILED: Generate API returned {response.status_code}")
        print(response.text)
        return
        
    data = response.json()
    print("[OK] Generate Plan successful")
    
    # Validate JSON structure
    plan_id = data.get("plan_id")
    res_data = data.get("data", {})
    calc = res_data.get("calculations", {})
    ai = res_data.get("ai_report", {})
    export = res_data.get("export_urls", {})
    
    print("\n[Validations]")
    print(f"Plan ID: {plan_id}")
    print(f"Investment Calculation: {calc.get('costs', {}).get('total_investment')}")
    print(f"Revenue Calculation: {calc.get('financials', {}).get('expected_revenue')}")
    print(f"Profit Calculation: {calc.get('financials', {}).get('expected_profit')}")
    print(f"ROI Calculation: {calc.get('financials', {}).get('roi_percentage')}")
    print(f"Break-Even: {calc.get('financials', {}).get('break_even_months')}")
    
    print(f"AI Report Exec Summary Exists: {bool(ai.get('executive_summary'))}")
    print(f"PDF URL: {export.get('pdf')}")
    print(f"Excel URL: {export.get('excel')}")
    
    # 2. Chat Advisor
    print("\n[2/4] Testing Chat Advisor...")
    chat_payload = {
        "user_id": user_id,
        "plan_id": plan_id,
        "message": "Give me a 1-sentence tip on reducing feed costs for my new broiler farm.",
        "history": []
    }
    chat_res = requests.post(f"{BASE_URL}/chat", json=chat_payload)
    if chat_res.status_code == 200:
        print(f"[OK] Chat successful: {chat_res.json().get('response')}")
    else:
        print(f"FAILED: Chat API returned {chat_res.status_code}")
        
    # 3. Get Plan History
    print("\n[3/4] Testing Plan History...")
    hist_res = requests.get(f"{BASE_URL}/history/{user_id}")
    if hist_res.status_code == 200:
        hist_data = hist_res.json()
        print(f"[OK] Plan History fetched. Count: {len(hist_data.get('history', []))}")
    else:
        print(f"FAILED: History API returned {hist_res.status_code}")

    # 4. Get Specific Plan
    print("\n[4/4] Testing Plan Retrieval...")
    plan_res = requests.get(f"{BASE_URL}/{plan_id}")
    if plan_res.status_code == 200:
        print("[OK] Specific Plan fetched successfully.")
    else:
        print(f"FAILED: Plan Retrieval API returned {plan_res.status_code}")

    print("\n==================================================")
    print("AUDIT TEST COMPLETE")
    print("==================================================")

if __name__ == "__main__":
    run_audit()
