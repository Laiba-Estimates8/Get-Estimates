from pathlib import Path

from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER, TA_LEFT
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.pdfbase.pdfmetrics import stringWidth
from reportlab.platypus import (
    Flowable,
    Image,
    KeepTogether,
    PageBreak,
    Paragraph,
    SimpleDocTemplate,
    Spacer,
    Table,
    TableStyle,
)

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "output" / "pdf" / "Get-Estimates-Off-Page-SEO-Consolidated-Progress-2026-09-02.pdf"
LOGO = ROOT / "apps" / "website" / "public" / "get-estimates-logo.png"

GREEN = colors.HexColor("#155D3A")
DARK = colors.HexColor("#123D2B")
GOLD = colors.HexColor("#D89B22")
CREAM = colors.HexColor("#F7F1E3")
PALE = colors.HexColor("#EEF5F1")
MUTED = colors.HexColor("#5D6C65")
LINE = colors.HexColor("#D6DED9")
RED = colors.HexColor("#A94442")
WHITE = colors.white

styles = getSampleStyleSheet()
styles.add(ParagraphStyle(name="TitleGE", parent=styles["Title"], fontName="Helvetica-Bold", fontSize=25, leading=29, textColor=GREEN, alignment=TA_LEFT, spaceAfter=8))
styles.add(ParagraphStyle(name="SubGE", parent=styles["Normal"], fontName="Helvetica", fontSize=10, leading=14, textColor=MUTED, spaceAfter=12))
styles.add(ParagraphStyle(name="H1GE", parent=styles["Heading1"], fontName="Helvetica-Bold", fontSize=18, leading=22, textColor=GREEN, spaceAfter=8))
styles.add(ParagraphStyle(name="H2GE", parent=styles["Heading2"], fontName="Helvetica-Bold", fontSize=12.5, leading=16, textColor=DARK, spaceBefore=7, spaceAfter=5))
styles.add(ParagraphStyle(name="BodyGE", parent=styles["BodyText"], fontName="Helvetica", fontSize=9, leading=13, textColor=DARK, spaceAfter=5))
styles.add(ParagraphStyle(name="SmallGE", parent=styles["BodyText"], fontName="Helvetica", fontSize=7.5, leading=10.2, textColor=MUTED, spaceAfter=3))
styles.add(ParagraphStyle(name="MetricBig", parent=styles["Normal"], fontName="Helvetica-Bold", fontSize=20, leading=22, textColor=GREEN, alignment=TA_CENTER))
styles.add(ParagraphStyle(name="MetricLabel", parent=styles["Normal"], fontName="Helvetica", fontSize=7.5, leading=9, textColor=MUTED, alignment=TA_CENTER))
styles.add(ParagraphStyle(name="Callout", parent=styles["BodyGE"], fontName="Helvetica-Bold", fontSize=9.2, leading=13, textColor=DARK, spaceAfter=0))


def P(text, style="BodyGE"):
    return Paragraph(text, styles[style])


def metric(value, label):
    return [P(value, "MetricBig"), P(label, "MetricLabel")]


def metric_table(items):
    data = [[metric(v, l) for v, l in items]]
    table = Table(data, colWidths=[43*mm] * len(items), rowHeights=[27*mm])
    table.setStyle(TableStyle([
        ("BACKGROUND", (0,0), (-1,-1), PALE),
        ("BOX", (0,0), (-1,-1), 0.7, LINE),
        ("INNERGRID", (0,0), (-1,-1), 0.5, LINE),
        ("VALIGN", (0,0), (-1,-1), "MIDDLE"),
        ("LEFTPADDING", (0,0), (-1,-1), 5),
        ("RIGHTPADDING", (0,0), (-1,-1), 5),
    ]))
    return table


def data_table(headers, rows, widths, font_size=7.6):
    data = [[P(f"<b>{h}</b>", "SmallGE") for h in headers]]
    for row in rows:
        data.append([P(str(v), "SmallGE") for v in row])
    t = Table(data, colWidths=[w*mm for w in widths], repeatRows=1, hAlign="LEFT")
    t.setStyle(TableStyle([
        ("BACKGROUND", (0,0), (-1,0), GREEN),
        ("TEXTCOLOR", (0,0), (-1,0), WHITE),
        ("BOX", (0,0), (-1,-1), 0.6, LINE),
        ("INNERGRID", (0,0), (-1,-1), 0.35, LINE),
        ("ROWBACKGROUNDS", (0,1), (-1,-1), [WHITE, PALE]),
        ("VALIGN", (0,0), (-1,-1), "TOP"),
        ("LEFTPADDING", (0,0), (-1,-1), 5),
        ("RIGHTPADDING", (0,0), (-1,-1), 5),
        ("TOPPADDING", (0,0), (-1,-1), 5),
        ("BOTTOMPADDING", (0,0), (-1,-1), 5),
        ("FONTSIZE", (0,0), (-1,-1), font_size),
    ]))
    return t


def callout(label, text, accent=GOLD):
    t = Table([[P(f"<font color='#{accent.hexval()[2:]}'><b>{label}</b></font><br/>{text}", "Callout")]], colWidths=[174*mm])
    t.setStyle(TableStyle([
        ("BACKGROUND", (0,0), (-1,-1), CREAM),
        ("BOX", (0,0), (-1,-1), 1.2, accent),
        ("LEFTPADDING", (0,0), (-1,-1), 10),
        ("RIGHTPADDING", (0,0), (-1,-1), 10),
        ("TOPPADDING", (0,0), (-1,-1), 8),
        ("BOTTOMPADDING", (0,0), (-1,-1), 8),
    ]))
    return t


class HorizontalBars(Flowable):
    def __init__(self, title, labels, values, maximum, bar_colors=None, width=174*mm, height=72*mm, suffix=""):
        super().__init__(); self.title=title; self.labels=labels; self.values=values; self.maximum=maximum; self.width=width; self.height=height; self.suffix=suffix
        self.bar_colors = bar_colors or [GREEN] * len(values)

    def draw(self):
        c=self.canv; c.saveState(); c.setFont("Helvetica-Bold", 11); c.setFillColor(DARK); c.drawString(0, self.height-12, self.title)
        top=self.height-30; label_w=54*mm; bar_w=self.width-label_w-14*mm; row_h=(self.height-36)/max(1,len(self.values))
        for i,(label,value) in enumerate(zip(self.labels,self.values)):
            y=top-i*row_h
            c.setFont("Helvetica", 7.5); c.setFillColor(MUTED); c.drawString(0,y+2,label)
            c.setFillColor(colors.HexColor("#E5ECE8")); c.roundRect(label_w,y,bar_w,7,3.5,fill=1,stroke=0)
            fill_w = bar_w * (value/self.maximum if self.maximum else 0)
            if value > 0:
                c.setFillColor(self.bar_colors[i]); c.roundRect(label_w,y,max(fill_w,2),7,3.5,fill=1,stroke=0)
            else:
                c.setStrokeColor(self.bar_colors[i]); c.setLineWidth(1.2); c.line(label_w,y,label_w,y+7)
            value_text=f"{value}{self.suffix}"
            c.setFont("Helvetica-Bold",7.5); c.setFillColor(DARK); c.drawRightString(self.width,y+1,value_text)
        c.restoreState()


class StackedProgress(Flowable):
    def __init__(self, complete, total, width=174*mm, height=34*mm):
        super().__init__(); self.complete=complete; self.total=total; self.width=width; self.height=height
    def draw(self):
        c=self.canv; c.saveState(); c.setFillColor(DARK); c.setFont("Helvetica-Bold",11); c.drawString(0,self.height-10,"14-day campaign completion")
        y=7; h=10; c.setFillColor(colors.HexColor("#E5ECE8")); c.roundRect(0,y,self.width,h,5,fill=1,stroke=0)
        done=self.width*self.complete/self.total; c.setFillColor(GREEN); c.roundRect(0,y,done,h,5,fill=1,stroke=0)
        c.setFont("Helvetica-Bold",8); c.setFillColor(DARK); c.drawString(0,y+14,f"{self.complete} complete ({self.complete/self.total*100:.1f}%)")
        c.drawRightString(self.width,y+14,f"{self.total-self.complete} remaining")
        c.restoreState()


def header_footer(canvas, doc):
    canvas.saveState(); w,h=A4
    canvas.setStrokeColor(LINE); canvas.setLineWidth(0.6); canvas.line(18*mm,h-16*mm,w-18*mm,h-16*mm)
    canvas.setFont("Helvetica-Bold",7.5); canvas.setFillColor(GREEN); canvas.drawString(18*mm,h-12*mm,"GET ESTIMATES | OFF-PAGE SEO PROGRESS")
    canvas.setFont("Helvetica",7.2); canvas.setFillColor(MUTED); canvas.drawRightString(w-18*mm,10*mm,f"2 September 2026 | Page {doc.page}")
    canvas.restoreState()


OUT.parent.mkdir(parents=True, exist_ok=True)
doc = SimpleDocTemplate(str(OUT), pagesize=A4, rightMargin=18*mm, leftMargin=18*mm, topMargin=22*mm, bottomMargin=17*mm, title="Get Estimates Off-Page SEO Consolidated Progress Report", author="Get Estimates")
story=[]

if LOGO.exists(): story += [Image(str(LOGO), width=32*mm, height=13*mm), Spacer(1,7*mm)]
story += [P("Off-Page SEO Consolidated Progress Report","TitleGE"), P("All completed and controlled work to date | Manager verification edition | 2 September 2026","SubGE")]
story += [metric_table([("3 / 14","campaign days complete"),("36","qualified prospects"),("10","tailored Priority A drafts"),("0","verified backlinks")]), Spacer(1,8*mm)]
story += [StackedProgress(3,14), Spacer(1,5*mm)]
story += [callout("CURRENT RESULT","Campaign ka 21.4% day-based plan complete hai. Foundation, prospect research aur Priority A draft preparation complete hain. Actual outreach, publication aur acquired backlinks abhi start/verify nahi hue; is liye outcome counts honestly zero report kiye gaye hain."), Spacer(1,6*mm)]
story += [P("Scope note","H2GE"), P("This PDF consolidates the current 14-day accelerated off-page campaign and records the earlier foundation evidence separately. Earlier plan items are not added to the 3/14 figure, preventing double-counting.")]

story += [PageBreak(), P("01 | Completed Work Summary","H1GE")]
story += [data_table(["Workstream","Verified completion","Output / control"],[
    ("Compressed Day 1","Complete","Baseline frozen; landing pages, exclusions, access rules and evidence vocabulary defined."),
    ("Compressed Day 2","Complete","36 prospects scored with URLs, contact paths, target pages, angles and quality status."),
    ("Compressed Day 3","Complete","10 tailored Priority A drafts, claims controls, landing-page QA and release statuses prepared."),
    ("Quality protection","Complete","Four unsuitable routes rejected; paid/link-exchange and spam tactics prohibited."),
    ("External outreach","Not started","No authorized sender/account action performed."),
    ("Earned-link outcome","Not achieved yet","No publication or live backlink independently verified."),
],[42,32,100])]
story += [Spacer(1,6*mm), P("Earlier foundation evidence - tracked separately","H2GE")]
story += [data_table(["Original item","Status","Treatment"],[
    ("Plan Day 1","Complete","Evidence retained; not repeated or counted again."),
    ("Plan Day 2","Complete","Outputs retained as campaign inputs."),
    ("Plan Day 3","Permanently blocked / skipped","Never relabel as complete without new direction."),
    ("Plan Day 4","Monitoring / blocked","Requires authenticated Search Console and GA4 outcome evidence."),
    ("Plan Day 5","Complete","Second-asset research evidence retained."),
],[38,45,91])]
story += [Spacer(1,6*mm), callout("HONEST STATUS BOUNDARY","Prepared research and drafts are completed SEO work, but they are not the same as sent outreach, publisher acceptance, live placements, referral traffic or ranking gains.",GREEN)]

story += [PageBreak(), P("02 | Progress Bar Graphs","H1GE")]
story += [HorizontalBars("Execution funnel",["Qualified prospects","Priority A drafts","Outreach sent","Verified backlinks"],[36,10,0,0],36,[GREEN,GOLD,MUTED,RED],height=72*mm), Spacer(1,5*mm)]
story += [P("Interpretation: 36 opportunities are researched, the first 10 have tailored drafts, and no item has moved to sent or live-backlink status.","SmallGE"), Spacer(1,7*mm)]
story += [HorizontalBars("Qualified prospect mix",["Priority A","Priority B","Priority C / test","Future / asset-gated"],[10,17,7,2],17,[GREEN,colors.HexColor("#2E7D57"),GOLD,MUTED],height=72*mm), Spacer(1,5*mm)]
story += [P("The prospect total is 36: 10 Priority A, 17 Priority B, 7 Priority C/test and 2 future asset-gated opportunities.","SmallGE"), Spacer(1,7*mm)]
story += [HorizontalBars("Priority A draft release state",["Awaiting sender approval","Destination QA hold"],[2,8],10,[GOLD,RED],height=48*mm)]
story += [P("Neither category is sent. Two drafts use currently verified destinations but still need sender approval; eight also require production checklist verification.","SmallGE")]

story += [PageBreak(), P("03 | Prospect Research and Draft Readiness","H1GE")]
story += [P("Priority A queue","H2GE")]
story += [data_table(["Prospect","Score","Draft status","Primary route"],[
    ("ADA Magazine","92","Destination QA hold","Planning checklist"),
    ("Pakistan Property Update","90","Destination QA hold","Planning checklist"),
    ("Institute of Architects Pakistan","89","Awaiting sender approval","Homepage"),
    ("Constructors Association of Pakistan","88","Destination QA hold","Planning checklist"),
    ("All Pakistan Furniture Makers Association","86","Awaiting sender approval","Inspiration gallery"),
    ("ASDS","85","Destination QA hold","Planning checklist"),
    ("Zameen","84","Destination QA hold","Planning checklist"),
    ("Graana Blog","83","Destination QA hold","Planning checklist"),
    ("Dawn Prism","82","Destination QA hold","Planning checklist"),
    ("Pakistan Green Building Council","80","Destination QA hold","Planning checklist"),
],[45,15,55,59])]
story += [Spacer(1,6*mm), P("Controls completed","H2GE")]
for text in [
    "Each draft has a unique subject line and prospect-specific value proposition.",
    "Approved claims are limited to public, supportable product statements.",
    "Paid followed links, reciprocal-link demands, fake reviews, PBNs and mass submissions are prohibited.",
    "A draft becomes Contacted only after an authorized send plus timestamp and receipt.",
    "A backlink becomes Live only after the destination and link attributes are independently checked.",
]: story += [P(f"- {text}")]

story += [PageBreak(), P("04 | Landing-Page and Evidence Verification","H1GE")]
story += [data_table(["Destination","Observed evidence","Decision"],[
    ("getestimates.pk homepage","Public result crawled 2 September; expected title and homeowner-planning content visible.","Pass for brand/association drafts"),
    ("Inspiration gallery","Public result visible with expected gallery title.","Pass with freshness note"),
    ("Main-gate guide","Public result crawled 2 September with expected main-gate title.","Pass for relevant pitches"),
    ("Home-project planning checklist","Route, component, metadata, fallback HTML and sitemap entry exist in source; fresh production fetch not reproduced.","Hold before outreach"),
    ("Empty/thin routes","Sampled pages reported no designs or remain unsuitable for link acquisition.","Excluded"),
],[46,88,40])]
story += [Spacer(1,7*mm), P("Evidence inventory","H2GE")]
story += [data_table(["Evidence artifact","What it proves"],[
    ("2026-09-01 campaign register","Baseline, landing-page queue, approvals and status definitions."),
    ("2026-09-02 prospect-wave-a register","36 retained prospects and four quality rejects."),
    ("Day 3 outreach drafts","10 tailored Priority A messages and release states."),
    ("Approved claims checklist","Safe claims, prohibited claims and link-compliance controls."),
    ("Day 3 landing-page QA","Destination pass/hold decisions."),
    ("Daily verification reports","Completed scope, blockers, totals and next handoff."),
],[72,102])]
story += [Spacer(1,7*mm), callout("VERIFICATION LIMIT","Search Console/GA4 ownership and setup were previously evidenced by the user, but this consolidated off-page report does not claim new authenticated traffic, ranking, conversion or backlink outcomes.")]

story += [PageBreak(), P("05 | Blockers, Authorization and Next Work","H1GE")]
story += [P("What is needed before external outreach","H2GE")]
story += [data_table(["Requirement","Current state","Owner action"],[
    ("Sender identity","Not approved","Confirm sender name, role and signature."),
    ("Business email / LinkedIn account","Not authorized","Login privately; never share passwords in chat."),
    ("IAP and APFMA send approval","Pending","Explicitly authorize the two release-ready drafts."),
    ("Planning checklist production QA","Pending","Verify raw and rendered page before releasing eight held drafts."),
    ("Publisher acceptance","External outcome","Monitor replies; do not pre-declare placement."),
],[46,44,84])]
story += [Spacer(1,7*mm), P("Day 4 action plan","H2GE")]
for text in [
    "Reverify the planning-checklist URL at raw and rendered production level.",
    "Create the outreach tracker with Draft, Approved, Sent, Response, Placement and Live-Link states.",
    "Prepare a manual-send packet for IAP and APFMA.",
    "Release nothing until the sender and channel are explicitly authorized.",
    "Record receipts and independently verify every claimed placement.",
]: story += [P(f"- {text}")]
story += [Spacer(1,8*mm), callout("MANAGER CONCLUSION","Off-page SEO preparation is progressing correctly: 3 of 14 campaign days are complete, 36 prospects are qualified and 10 tailored drafts exist. The next measurable milestone is authorized outreach. Rankings and backlinks cannot be guaranteed or marked complete before third-party acceptance and live verification.",GREEN)]

doc.build(story, onFirstPage=header_footer, onLaterPages=header_footer)
print(OUT)
