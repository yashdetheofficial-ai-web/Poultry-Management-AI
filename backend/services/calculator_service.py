from models.planner_models import PlannerInput
from core.supabase_client import supabase
import math

class CalculatorService:
    def calculate_plan(self, input_data: PlannerInput) -> dict:
        # Default rates (fallback)
        rates = {
            "bird_rate": 35.0,
            "feed_rate": 38.0,
            "egg_rate": 5.5,
            "medicine_rate_per_bird": 3.0,
            "construction_rate_per_sqft": 250.0,
            "labor_rate_per_day": 500.0,
        }
        
        # Try fetching from separated DB tables
        def get_rate(table: str, col: str, default: float) -> float:
            try:
                res = supabase.table(table).select(col).eq("state", input_data.state).eq("district", input_data.district).execute()
                if res.data and len(res.data) > 0:
                    val = res.data[0].get(col)
                    return float(val) if val is not None else default
            except Exception as e:
                print(f"Error fetching {col} from {table}: {e}")
            return default

        rates["bird_rate"] = get_rate("bird_rates", "rate", rates["bird_rate"])
        rates["feed_rate"] = get_rate("feed_rates", "rate", rates["feed_rate"])
        rates["egg_rate"] = get_rate("egg_rates", "rate", rates["egg_rate"])
        rates["medicine_rate_per_bird"] = get_rate("medicine_rates", "rate_per_bird", rates["medicine_rate_per_bird"])
        rates["construction_rate_per_sqft"] = get_rate("construction_rates", "rate_per_sqft", rates["construction_rate_per_sqft"])
        rates["labor_rate_per_day"] = get_rate("labor_rates", "rate_per_day", rates["labor_rate_per_day"])

        # Template settings (fallback)
        templates = {
            "sqft_per_bird": 1.2,
            "water_storage_per_bird_liters": 0.5,
            "cycle_duration_days": 45,
            "avg_mortality_rate": 5.0,
        }

        try:
            res_farm = supabase.table("farm_types").select("id, cycle_duration_days, avg_mortality_rate").eq("name", input_data.farm_type).execute()
            if res_farm.data and len(res_farm.data) > 0:
                farm = res_farm.data[0]
                templates["cycle_duration_days"] = farm["cycle_duration_days"]
                templates["avg_mortality_rate"] = float(farm["avg_mortality_rate"])
                
                res_temp = supabase.table("construction_templates").select("*").eq("farm_type_id", farm["id"]).execute()
                if res_temp.data and len(res_temp.data) > 0:
                    templates["sqft_per_bird"] = float(res_temp.data[0]["sqft_per_bird"])
                    templates["water_storage_per_bird_liters"] = float(res_temp.data[0]["water_storage_per_bird_liters"])
        except Exception as e:
            print(f"Error fetching templates: {e}")

        if getattr(input_data, 'shed_type', 'Non-AC') == 'AC':
            rates["construction_rate_per_sqft"] += 150.0  # AC sheds need better insulation
            templates["avg_mortality_rate"] *= 0.8        # AC sheds reduce mortality

        # 1. Construction & Infrastructure Calculations
        required_shed_area = input_data.bird_count * templates["sqft_per_bird"]
        required_open_area = required_shed_area * 0.20 # 20% open area
        feed_storage_area = (input_data.bird_count / 1000) * 50.0
        water_storage_capacity = input_data.bird_count * templates["water_storage_per_bird_liters"]
        waste_management_area = required_shed_area * 0.10
        worker_space = 150.0 # fixed min
        parking_area = 200.0 # fixed min
        office_area = 100.0 # fixed min
        biosecurity_zone = 50.0 # fixed min

        total_construction_area = required_shed_area + feed_storage_area + waste_management_area + worker_space + office_area
        construction_cost = total_construction_area * rates["construction_rate_per_sqft"]
        land_development_cost = total_construction_area * 50.0 # Base land prep

        # 2. Material Estimation (Rough approximation based on area)
        cement_bags = math.ceil(total_construction_area * 0.15)
        bricks = math.ceil(total_construction_area * 4.5)
        steel_ton = (total_construction_area * 0.002)
        roof_sheets = total_construction_area * 1.1

        material_list = [
            {"item": "Cement", "quantity": cement_bags, "unit": "Bags", "unit_cost": 380, "total_cost": cement_bags * 380},
            {"item": "Bricks", "quantity": bricks, "unit": "Nos", "unit_cost": 6, "total_cost": bricks * 6},
            {"item": "Steel", "quantity": round(steel_ton, 2), "unit": "Ton", "unit_cost": 65000, "total_cost": steel_ton * 65000},
            {"item": "Roof Sheets", "quantity": math.ceil(roof_sheets), "unit": "SqFt", "unit_cost": 45, "total_cost": roof_sheets * 45},
            {"item": "Misc (Plumbing/Electric)", "quantity": 1, "unit": "Lot", "unit_cost": 50000, "total_cost": 50000}
        ]

        # 3. Equipment Cost
        # 1 feeder & drinker per 50 birds
        feeders_req = math.ceil(input_data.bird_count / 50)
        drinkers_req = math.ceil(input_data.bird_count / 50)
        fans_req = math.ceil(input_data.bird_count / 2500)
        brooders_req = math.ceil(input_data.bird_count / 1000)

        equipment_list = [
            {"item": "Feeders", "quantity": feeders_req, "unit_cost": 150, "total_cost": feeders_req * 150},
            {"item": "Drinkers", "quantity": drinkers_req, "unit_cost": 350, "total_cost": drinkers_req * 350},
            {"item": "Fans", "quantity": fans_req, "unit_cost": 12000, "total_cost": fans_req * 12000},
            {"item": "Brooders", "quantity": brooders_req, "unit_cost": 3500, "total_cost": brooders_req * 3500},
            {"item": "Water Tank", "quantity": 1, "unit_cost": 5000, "total_cost": 5000}
        ]
        
        if getattr(input_data, 'shed_type', 'Non-AC') == 'AC':
            ac_units = math.ceil(input_data.bird_count / 2000)
            equipment_list.append({"item": "AC / Cooling Pad System", "quantity": ac_units, "unit_cost": 45000, "total_cost": ac_units * 45000})

        equipment_cost = sum([e["total_cost"] for e in equipment_list])

        # 4. Operational Costs (Per Cycle/Batch)
        bird_purchase_cost = input_data.bird_count * rates["bird_rate"]
        
        # Feed consumption: approx 3kg per bird for broiler over 45 days
        feed_kg_per_bird = 3.0 if "broiler" in input_data.farm_type.lower() else 40.0
        total_feed_kg = input_data.bird_count * feed_kg_per_bird
        feed_cost = total_feed_kg * rates["feed_rate"]
        
        medicine_cost = input_data.bird_count * rates["medicine_rate_per_bird"]
        vaccination_cost = input_data.bird_count * 1.5 # fixed
        
        cycle_months = templates["cycle_duration_days"] / 30.0
        labor_cost = 2 * rates["labor_rate_per_day"] * 30 * cycle_months # Assume 2 laborers
        electricity_cost = 3000 * cycle_months
        if getattr(input_data, 'shed_type', 'Non-AC') == 'AC':
            electricity_cost *= 2.5 # AC uses significantly more power
        water_cost = 1000 * cycle_months
        transportation_cost = 5000 * cycle_months
        
        operational_cost = bird_purchase_cost + feed_cost + medicine_cost + vaccination_cost + labor_cost + electricity_cost + water_cost + transportation_cost

        # 5. Financial Overview
        total_investment = land_development_cost + construction_cost + equipment_cost + operational_cost
        
        # Revenue calculation
        surviving_birds = input_data.bird_count * (1 - (templates["avg_mortality_rate"]/100))
        
        if "layer" in input_data.farm_type.lower():
            # Layer cycle is approx 18 months (72 weeks)
            eggs_per_bird = 320 # per cycle
            expected_revenue = surviving_birds * eggs_per_bird * rates["egg_rate"]
            # Also add culled bird sale value at end of cycle
            expected_revenue += surviving_birds * 1.5 * (rates["bird_rate"] * 2) # approx 1.5kg cull weight
            # Adjust feed cost specifically for Layer if it was calculated wrong (it uses 40kg for 18 months which is fine)
            if cycle_months < 12:
                # Force cycle_months to 18 for realistic Layer numbers if DB had default 45 days
                cycle_months = 18.0
                # recalculate some time-based costs
                labor_cost = 2 * rates["labor_rate_per_day"] * 30 * cycle_months
                electricity_cost = 3000 * cycle_months
                if getattr(input_data, 'shed_type', 'Non-AC') == 'AC':
                    electricity_cost *= 2.5
                water_cost = 1000 * cycle_months
                transportation_cost = 5000 * cycle_months
                operational_cost = bird_purchase_cost + feed_cost + medicine_cost + vaccination_cost + labor_cost + electricity_cost + water_cost + transportation_cost
                total_investment = land_development_cost + construction_cost + equipment_cost + operational_cost
        else:
            # Broiler: approx 2kg weight
            avg_weight_kg = 2.2
            expected_revenue = surviving_birds * avg_weight_kg * (rates["bird_rate"] * 2.8)
            
        expected_profit = expected_revenue - operational_cost
        net_profit_margin = (expected_profit / expected_revenue) * 100 if expected_revenue > 0 else 0
        roi_percentage = (expected_profit / total_investment) * 100 if total_investment > 0 else 0
        
        break_even_months = (total_investment / expected_profit) * cycle_months if expected_profit > 0 else 0

        # 6. Roadmap
        roadmap = [
            {"phase": "Phase 1: Land Selection", "duration": "1 Week", "description": "Identify a location with good ventilation, far from residential areas, with reliable water and electricity supply. Ensure legal compliance and zoning laws."},
            {"phase": "Phase 2: Farm Design", "duration": "1 Week", "description": "Draft a shed layout prioritizing east-west orientation to minimize direct sunlight. Plan for feed storage, waste management, and biosecurity zones."},
            {"phase": "Phase 3: Construction", "duration": "4 Weeks", "description": "Build the shed with proper roofing, side walls (mesh/curtains), and cemented flooring. Set up water tanks, plumbing, and electrical wiring."},
            {"phase": "Phase 4: Equipment Installation", "duration": "1 Week", "description": "Install feeders, drinkers, brooders, and ventilation fans. For AC sheds, set up cooling pads and climate control systems. Test all systems thoroughly."},
            {"phase": "Phase 5: Bird Procurement", "duration": "1 Week", "description": "Source high-quality day-old chicks from reputed hatcheries. Prepare the brooder area with proper temperature and initial feed/water setup before arrival."},
            {"phase": "Phase 6: Operations", "duration": f"{math.ceil(cycle_months * 4)} Weeks", "description": "Daily monitoring of feed, water, and bird health. Follow strict vaccination schedules, maintain biosecurity, and manage litter to prevent diseases."},
            {"phase": "Phase 7: Sales & Marketing", "duration": "Ongoing", "description": "Establish tie-ups with local wholesalers and retailers. Monitor market rates closely and plan the flock harvesting to maximize profit margins."},
        ]

        return {
            "infrastructure": {
                "required_shed_area": required_shed_area,
                "required_open_area": required_open_area,
                "feed_storage_area": feed_storage_area,
                "water_storage_capacity": water_storage_capacity,
                "waste_management_area": waste_management_area,
                "worker_space": worker_space,
                "parking_area": parking_area,
                "office_area": office_area,
                "biosecurity_zone": biosecurity_zone
            },
            "costs": {
                "land_development_cost": land_development_cost,
                "construction_cost": construction_cost,
                "equipment_cost": equipment_cost,
                "bird_purchase_cost": bird_purchase_cost,
                "feed_cost": feed_cost,
                "medicine_cost": medicine_cost,
                "vaccination_cost": vaccination_cost,
                "labor_cost": labor_cost,
                "electricity_cost": electricity_cost,
                "water_cost": water_cost,
                "transportation_cost": transportation_cost,
                "operational_cost": operational_cost,
                "total_investment": total_investment
            },
            "financials": {
                "expected_revenue": expected_revenue,
                "expected_profit": expected_profit,
                "net_profit_margin": net_profit_margin,
                "roi_percentage": roi_percentage,
                "break_even_months": break_even_months
            },
            "materials": material_list,
            "equipment": equipment_list,
            "roadmap": roadmap
        }
