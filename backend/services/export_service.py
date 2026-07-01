import os
import io
import matplotlib.pyplot as plt
from reportlab.lib.pagesizes import letter
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle, Image, PageBreak
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib import colors
import openpyxl
from openpyxl.styles import Font, Alignment, PatternFill
from core.supabase_client import supabase
import uuid
import numpy as np

class ExportService:
    def __init__(self):
        self.temp_dir = "temp_charts"
        os.makedirs(self.temp_dir, exist_ok=True)

    def _generate_pie_chart(self, data: dict, title: str, filename: str):
        labels = list(data.keys())
        sizes = list(data.values())
        fig, ax = plt.subplots(figsize=(6, 4))
        ax.pie(sizes, labels=labels, autopct='%1.1f%%', startangle=90, colors=['#00E5A8', '#161B21', '#4A90E2', '#F5A623', '#D0021B'])
        ax.axis('equal')
        plt.title(title)
        filepath = os.path.join(self.temp_dir, filename)
        plt.savefig(filepath, transparent=True)
        plt.close(fig)
        return filepath

    def _generate_bar_chart(self, x_labels: list, y_values: list, title: str, filename: str, color='#4A90E2'):
        fig, ax = plt.subplots(figsize=(6, 4))
        ax.bar(x_labels, y_values, color=color)
        plt.title(title)
        filepath = os.path.join(self.temp_dir, filename)
        plt.savefig(filepath, transparent=True)
        plt.close(fig)
        return filepath

    def _generate_line_chart(self, x_labels: list, y_values: list, title: str, filename: str, color='#00E5A8'):
        fig, ax = plt.subplots(figsize=(6, 4))
        ax.plot(x_labels, y_values, marker='o', color=color, linewidth=2)
        plt.title(title)
        plt.grid(True, linestyle='--', alpha=0.5)
        filepath = os.path.join(self.temp_dir, filename)
        plt.savefig(filepath, transparent=True)
        plt.close(fig)
        return filepath

    def _safe_str(self, value) -> str:
        """Convert any AI field value to a plain string.
        Gemini may return a list for fields like recommendations; join them.
        """
        if value is None:
            return 'N/A'
        if isinstance(value, list):
            return '\n'.join(str(item) for item in value)
        return str(value)

    def _safe_para(self, text, style) -> 'Paragraph':
        """Convert raw text (with newlines) to a ReportLab-safe Paragraph."""
        text = self._safe_str(text)
        # ReportLab Paragraph does not support raw \n — replace with <br/>
        safe = text.replace('\r\n', '<br/>').replace('\n', '<br/>').replace('\r', '<br/>')
        return Paragraph(safe, style)

    def generate_pdf(self, plan_data: dict) -> str:
        pdf_filename = f"business_plan_{uuid.uuid4().hex}.pdf"
        pdf_path = os.path.join(self.temp_dir, pdf_filename)
        
        doc = SimpleDocTemplate(pdf_path, pagesize=letter)
        styles = getSampleStyleSheet()
        title_style = styles['Title']
        heading_style = styles['Heading2']
        normal_style = styles['Normal']
        
        elements = []
        
        # Cover Page
        elements.append(Paragraph("Poultry Business Plan", title_style))
        elements.append(Spacer(1, 20))
        elements.append(Paragraph(f"Farm Type: {plan_data.get('inputs', {}).get('farm_type', 'N/A')}", heading_style))
        elements.append(Paragraph(f"Location: {plan_data.get('inputs', {}).get('state', '')}, {plan_data.get('inputs', {}).get('district', '')}", normal_style))
        elements.append(PageBreak())
        
        # AI Executive Summary
        elements.append(Paragraph("Executive Summary", heading_style))
        ai_data = plan_data.get('ai_report', {})
        elements.append(self._safe_para(ai_data.get('executive_summary'), normal_style))
        elements.append(Spacer(1, 20))
        
        # Financial Summary
        elements.append(Paragraph("Financial Overview", heading_style))
        fin = plan_data.get('calculations', {}).get('financials', {})
        costs = plan_data.get('calculations', {}).get('costs', {})
        
        fin_data = [
            ["Metric", "Value"],
            ["Total Investment", f"Rs. {costs.get('total_investment', 0):,.2f}"],
            ["Expected Revenue", f"Rs. {fin.get('expected_revenue', 0):,.2f}"],
            ["Expected Profit", f"Rs. {fin.get('expected_profit', 0):,.2f}"],
            ["ROI Percentage", f"{fin.get('roi_percentage', 0):.2f} %"],
            ["Break Even (Months)", f"{fin.get('break_even_months', 0):.1f}"]
        ]
        
        t = Table(fin_data)
        t.setStyle(TableStyle([
            ('BACKGROUND', (0,0), (-1,0), colors.HexColor('#0E1215')),
            ('TEXTCOLOR', (0,0), (-1,0), colors.whitesmoke),
            ('ALIGN', (0,0), (-1,-1), 'CENTER'),
            ('FONTNAME', (0,0), (-1,0), 'Helvetica-Bold'),
            ('BOTTOMPADDING', (0,0), (-1,0), 12),
            ('BACKGROUND', (0,1), (-1,-1), colors.beige),
            ('GRID', (0,0), (-1,-1), 1, colors.black)
        ]))
        elements.append(t)
        elements.append(PageBreak())

        # Generated Charts
        elements.append(Paragraph("Data Visualizations", heading_style))
        
        try:
            uid = uuid.uuid4().hex
            
            # 1. Investment Breakdown
            inv_data = {
                "Const & Land": costs.get("land_development_cost", 0) + costs.get("construction_cost", 0),
                "Equipment": costs.get("equipment_cost", 0),
                "Ops": costs.get("operational_cost", 0)
            }
            c1 = self._generate_pie_chart(inv_data, "Investment Breakdown", f"c1_{uid}.png")
            elements.append(Image(c1, width=400, height=250))
            elements.append(Spacer(1, 20))
            
            # 2. Expense Distribution
            exp_data = {
                "Feed": costs.get("feed_cost", 0),
                "Bird": costs.get("bird_purchase_cost", 0),
                "Labor": costs.get("labor_cost", 0),
                "Med/Vac": costs.get("medicine_cost", 0) + costs.get("vaccination_cost", 0)
            }
            c2 = self._generate_pie_chart(exp_data, "Expense Distribution", f"c2_{uid}.png")
            elements.append(Image(c2, width=400, height=250))
            elements.append(PageBreak())

            # 3. Revenue Forecast (5 years projected arbitrarily)
            rev = fin.get("expected_revenue", 0)
            years = ["Y1", "Y2", "Y3", "Y4", "Y5"]
            revs = [rev, rev*1.05, rev*1.10, rev*1.15, rev*1.20]
            c3 = self._generate_bar_chart(years, revs, "Revenue Forecast (5 Years)", f"c3_{uid}.png")
            elements.append(Image(c3, width=400, height=250))
            elements.append(Spacer(1, 20))

            # 4. Profit Projection
            prof = fin.get("expected_profit", 0)
            profs = [prof, prof*1.08, prof*1.15, prof*1.22, prof*1.30]
            c4 = self._generate_bar_chart(years, profs, "Profit Projection (5 Years)", f"c4_{uid}.png", color="#00E5A8")
            elements.append(Image(c4, width=400, height=250))
            elements.append(PageBreak())

            # 5. ROI Trend
            roi = fin.get("roi_percentage", 0)
            rois = [roi, roi*1.02, roi*1.05, roi*1.08, roi*1.1]
            c5 = self._generate_line_chart(years, rois, "ROI Trend (5 Years)", f"c5_{uid}.png", color="#F5A623")
            elements.append(Image(c5, width=400, height=250))
            elements.append(Spacer(1, 20))

            # 6. Break-Even Timeline
            b_months = fin.get("break_even_months", 0)
            c6 = self._generate_bar_chart(["Break-Even Target"], [b_months], "Break-Even Timeline (Months)", f"c6_{uid}.png", color="#D0021B")
            elements.append(Image(c6, width=400, height=250))
            
        except Exception as e:
            print(f"Failed to generate charts: {e}")

        elements.append(PageBreak())
        
        # Recommendations
        elements.append(Paragraph("Recommendations & Risk Analysis", heading_style))
        elements.append(self._safe_para(ai_data.get('risk_analysis', 'None'), normal_style))
        elements.append(Spacer(1, 10))
        elements.append(self._safe_para(ai_data.get('recommendations', 'None'), normal_style))
        elements.append(Spacer(1, 10))
        elements.append(Paragraph("Market Analysis", heading_style))
        elements.append(self._safe_para(ai_data.get('market_analysis', 'None'), normal_style))
        elements.append(Spacer(1, 10))
        elements.append(Paragraph("Growth Strategy", heading_style))
        elements.append(self._safe_para(ai_data.get('growth_strategy', 'None'), normal_style))
        
        try:
            doc.build(elements)
        except Exception as e:
            print(f"PDF build error: {e}")
            return ""
        
        # Upload to Supabase Storage
        try:
            with open(pdf_path, 'rb') as f:
                res = supabase.storage.from_("reports").upload(f"reports/{pdf_filename}", f)
            public_url = supabase.storage.from_("reports").get_public_url(f"reports/{pdf_filename}")
            return public_url
        except Exception as e:
            print(f"Supabase Storage Upload Error: {e}")
            return f"/local_downloads/{pdf_filename}" 

    def generate_excel(self, plan_data: dict) -> str:
        wb = openpyxl.Workbook()
        
        # 1. Executive Summary
        ws1 = wb.active
        ws1.title = "Executive Summary"
        ws1['A1'] = "Poultry Business Plan"
        ws1['A1'].font = Font(size=14, bold=True)
        ws1.append([])
        ai_data = plan_data.get('ai_report', {})
        ws1.append(["Executive Summary", self._safe_str(ai_data.get('executive_summary'))])
        ws1.append(["Market Analysis", self._safe_str(ai_data.get('market_analysis'))])
        ws1.append(["Recommendations", self._safe_str(ai_data.get('recommendations'))])
        ws1.append(["Risk Analysis", self._safe_str(ai_data.get('risk_analysis'))])
        ws1.append(["Growth Strategy", self._safe_str(ai_data.get('growth_strategy'))])
        
        # 2. Investment Breakdown
        ws2 = wb.create_sheet(title="Investment Breakdown")
        ws2.append(["Category", "Amount"])
        costs = plan_data.get('calculations', {}).get('costs', {})
        ws2.append(["Land Development", costs.get("land_development_cost", 0)])
        ws2.append(["Construction", costs.get("construction_cost", 0)])
        ws2.append(["Equipment", costs.get("equipment_cost", 0)])
        ws2.append(["Operational", costs.get("operational_cost", 0)])
        ws2.append(["Total Investment", costs.get("total_investment", 0)])
        
        # 3. Construction Plan
        ws3 = wb.create_sheet(title="Construction Plan")
        ws3.append(["Area Type", "Measurement"])
        infra = plan_data.get('calculations', {}).get('infrastructure', {})
        for k, v in infra.items():
            ws3.append([k.replace("_", " ").title(), v])
            
        # 4. Material List
        ws4 = wb.create_sheet(title="Material List")
        ws4.append(["Item", "Quantity", "Unit", "Unit Cost", "Total Cost"])
        materials = plan_data.get('calculations', {}).get('materials', [])
        for m in materials:
            ws4.append([m.get("item"), m.get("quantity"), m.get("unit"), m.get("unit_cost"), m.get("total_cost")])
            
        # 5. Equipment List
        ws5 = wb.create_sheet(title="Equipment List")
        ws5.append(["Item", "Quantity", "Unit Cost", "Total Cost"])
        equipment = plan_data.get('calculations', {}).get('equipment', [])
        for e in equipment:
            ws5.append([e.get("item"), e.get("quantity"), e.get("unit_cost"), e.get("total_cost")])
            
        # 6. Revenue Forecast
        fin = plan_data.get('calculations', {}).get('financials', {})
        ws6 = wb.create_sheet(title="Revenue Forecast")
        ws6.append(["Metric", "Value"])
        ws6.append(["Expected Revenue", fin.get("expected_revenue", 0)])
        
        # 7. Profit Forecast
        ws7 = wb.create_sheet(title="Profit Forecast")
        ws7.append(["Metric", "Value"])
        ws7.append(["Expected Profit", fin.get("expected_profit", 0)])
        ws7.append(["Net Profit Margin (%)", fin.get("net_profit_margin", 0)])
        
        # 8. ROI Analysis
        ws8 = wb.create_sheet(title="ROI Analysis")
        ws8.append(["Metric", "Value"])
        ws8.append(["ROI Percentage (%)", fin.get("roi_percentage", 0)])
        
        # 9. Break-Even Analysis
        ws9 = wb.create_sheet(title="Break-Even Analysis")
        ws9.append(["Metric", "Value"])
        ws9.append(["Break Even (Months)", fin.get("break_even_months", 0)])
        
        excel_filename = f"business_plan_{uuid.uuid4().hex}.xlsx"
        excel_path = os.path.join(self.temp_dir, excel_filename)
        wb.save(excel_path)
        
        try:
            with open(excel_path, 'rb') as f:
                res = supabase.storage.from_("reports").upload(f"excel/{excel_filename}", f)
            public_url = supabase.storage.from_("reports").get_public_url(f"excel/{excel_filename}")
            return public_url
        except Exception as e:
            print(f"Supabase Storage Upload Error: {e}")
            return f"/local_downloads/{excel_filename}"
