from pathlib import Path
from docx import Document
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT, WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches, Pt, RGBColor


ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "output" / "documents" / "Get-Estimates-3-Day-Off-Page-SEO-Plan.docx"
OUT = ROOT / "output" / "documents" / "Get-Estimates-Complete-Off-Page-SEO-Plan.docx"

GREEN = "174A3B"
GREEN_2 = "24745B"
GREEN_LIGHT = "E7F0EC"
GOLD = "C49A52"
CREAM = "F5F1E8"
INK = "1D2925"
MUTED = "60706A"
LINE = "D5DEDA"
WHITE = "FFFFFF"
AMBER = "B97812"


def rgb(value):
    return RGBColor.from_string(value)


def set_run(run, size=10.5, bold=False, color=INK, font="Aptos", italic=False):
    run.font.name = font
    run._element.get_or_add_rPr().rFonts.set(qn("w:ascii"), font)
    run._element.get_or_add_rPr().rFonts.set(qn("w:hAnsi"), font)
    run.font.size = Pt(size)
    run.font.bold = bold
    run.font.italic = italic
    run.font.color.rgb = rgb(color)


def replace_paragraph_text(paragraph, old, new):
    if old not in paragraph.text:
        return False
    full = paragraph.text.replace(old, new)
    for run in paragraph.runs:
        run._element.getparent().remove(run._element)
    run = paragraph.add_run(full)
    size = 10.5
    color = INK
    bold = paragraph.style.name.startswith("Heading")
    if paragraph.style.name == "Heading 1":
        size, color = 16, GREEN
    elif paragraph.style.name == "Heading 2":
        size, color = 13, GREEN_2
    set_run(run, size=size, bold=bold, color=color)
    return True


def set_cell_shading(cell, fill):
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = tc_pr.find(qn("w:shd"))
    if shd is None:
        shd = OxmlElement("w:shd")
        tc_pr.append(shd)
    shd.set(qn("w:fill"), fill)


def set_cell_margins(cell, top=75, start=120, bottom=75, end=120):
    tc_pr = cell._tc.get_or_add_tcPr()
    tc_mar = tc_pr.first_child_found_in("w:tcMar")
    if tc_mar is None:
        tc_mar = OxmlElement("w:tcMar")
        tc_pr.append(tc_mar)
    for margin, value in (("top", top), ("start", start), ("bottom", bottom), ("end", end)):
        node = tc_mar.find(qn(f"w:{margin}"))
        if node is None:
            node = OxmlElement(f"w:{margin}")
            tc_mar.append(node)
        node.set(qn("w:w"), str(value))
        node.set(qn("w:type"), "dxa")


def set_repeat_table_header(row):
    tr_pr = row._tr.get_or_add_trPr()
    tbl_header = OxmlElement("w:tblHeader")
    tbl_header.set(qn("w:val"), "true")
    tr_pr.append(tbl_header)


def set_table_geometry(table, widths_dxa, indent=120):
    table.autofit = False
    table.alignment = WD_TABLE_ALIGNMENT.LEFT
    tbl_pr = table._tbl.tblPr
    tbl_w = tbl_pr.find(qn("w:tblW"))
    if tbl_w is None:
        tbl_w = OxmlElement("w:tblW")
        tbl_pr.append(tbl_w)
    tbl_w.set(qn("w:w"), str(sum(widths_dxa)))
    tbl_w.set(qn("w:type"), "dxa")
    tbl_ind = tbl_pr.find(qn("w:tblInd"))
    if tbl_ind is None:
        tbl_ind = OxmlElement("w:tblInd")
        tbl_pr.append(tbl_ind)
    tbl_ind.set(qn("w:w"), str(indent))
    tbl_ind.set(qn("w:type"), "dxa")
    grid = table._tbl.tblGrid
    for child in list(grid):
        grid.remove(child)
    for width in widths_dxa:
        col = OxmlElement("w:gridCol")
        col.set(qn("w:w"), str(width))
        grid.append(col)
    for row in table.rows:
        for idx, cell in enumerate(row.cells):
            tc_pr = cell._tc.get_or_add_tcPr()
            tc_w = tc_pr.find(qn("w:tcW"))
            if tc_w is None:
                tc_w = OxmlElement("w:tcW")
                tc_pr.append(tc_w)
            tc_w.set(qn("w:w"), str(widths_dxa[idx]))
            tc_w.set(qn("w:type"), "dxa")
            set_cell_margins(cell)


def set_table_borders(table, color=LINE, size=6):
    tbl_pr = table._tbl.tblPr
    borders = tbl_pr.find(qn("w:tblBorders"))
    if borders is None:
        borders = OxmlElement("w:tblBorders")
        tbl_pr.append(borders)
    for edge in ("top", "left", "bottom", "right", "insideH", "insideV"):
        node = borders.find(qn(f"w:{edge}"))
        if node is None:
            node = OxmlElement(f"w:{edge}")
            borders.append(node)
        node.set(qn("w:val"), "single")
        node.set(qn("w:sz"), str(size))
        node.set(qn("w:color"), color)


def add_text(doc, text, style=None, bold=False, color=INK, size=None, after=None, align=None, italic=False):
    p = doc.add_paragraph(style=style)
    if align is not None:
        p.alignment = align
    if after is not None:
        p.paragraph_format.space_after = Pt(after)
    r = p.add_run(text)
    set_run(r, size=size or 10.5, bold=bold, color=color, italic=italic)
    return p


def add_bullet(doc, text, level=0):
    p = doc.add_paragraph(style="List Bullet" if level == 0 else "List Bullet 2")
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.line_spacing = 1.25
    set_run(p.add_run(text), size=10.5)
    return p


def add_callout(doc, title, body, fill=CREAM, accent=GOLD):
    table = doc.add_table(rows=1, cols=1)
    set_table_geometry(table, [9360])
    set_table_borders(table, color=fill, size=0)
    cell = table.cell(0, 0)
    set_cell_shading(cell, fill)
    set_cell_margins(cell, top=150, start=180, bottom=150, end=180)
    tc_pr = cell._tc.get_or_add_tcPr()
    tc_borders = OxmlElement("w:tcBorders")
    edge = OxmlElement("w:left")
    edge.set(qn("w:val"), "single")
    edge.set(qn("w:sz"), "28")
    edge.set(qn("w:color"), accent)
    tc_borders.append(edge)
    tc_pr.append(tc_borders)
    p = cell.paragraphs[0]
    p.paragraph_format.space_after = Pt(4)
    set_run(p.add_run(title), size=11, bold=True, color=GREEN)
    p2 = cell.add_paragraph()
    p2.paragraph_format.space_after = Pt(0)
    p2.paragraph_format.line_spacing = 1.2
    set_run(p2.add_run(body), size=10)
    spacer = doc.add_paragraph()
    spacer.paragraph_format.space_after = Pt(1)
    spacer.paragraph_format.line_spacing = Pt(1)


def add_matrix(doc, headers, rows, widths_dxa, header_fill=GREEN):
    table = doc.add_table(rows=1, cols=len(headers))
    set_table_geometry(table, widths_dxa)
    set_table_borders(table)
    hdr = table.rows[0]
    set_repeat_table_header(hdr)
    for i, label in enumerate(headers):
        set_cell_shading(hdr.cells[i], header_fill)
        p = hdr.cells[i].paragraphs[0]
        p.paragraph_format.space_after = Pt(0)
        set_run(p.add_run(label), size=8.5, bold=True, color=WHITE)
    for ridx, row in enumerate(rows):
        cells = table.add_row().cells
        if ridx % 2 == 1:
            for cell in cells:
                set_cell_shading(cell, CREAM)
        for i, value in enumerate(row):
            cells[i].vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
            p = cells[i].paragraphs[0]
            p.paragraph_format.space_after = Pt(0)
            p.paragraph_format.line_spacing = 1.1
            set_run(p.add_run(str(value)), size=8.3, bold=(i == 0), color=GREEN if i == 0 else INK)
    set_table_geometry(table, widths_dxa)
    spacer = doc.add_paragraph()
    spacer.paragraph_format.space_after = Pt(1)
    spacer.paragraph_format.line_spacing = Pt(1)
    return table


def section_heading(doc, number, title):
    p = doc.add_paragraph(style="Heading 1")
    p.paragraph_format.keep_with_next = True
    set_run(p.add_run(f"{number}  {title}"), size=16, bold=True, color=GREEN)


def page_break(doc):
    doc.add_page_break()


doc = Document(SOURCE)

# Upgrade the short sprint document into the complete campaign plan.
paragraph_replacements = {
    "THREE-DAY EXECUTION SPRINT": "90-DAY AUTHORITY PROGRAM",
    "Version 1.0": "Complete campaign edition",
    "Approve this sprint as completion of the initial off-page SEO implementation.": "Approve this 90-day program as the initial off-page SEO campaign.",
    "Initial off-page SEO execution: COMPLETE after all acceptance checks pass.": "Initial off-page SEO campaign: COMPLETE after the 90-day acceptance checks pass.",
    "One credible, original asset is live or approved for immediate publishing.": "At least three original linkable resources are published and actively promoted.",
    "At least 100 prospects are qualified and scored; the first outreach wave is sent.": "At least 250 prospects are qualified and scored, with all planned outreach waves recorded.",
    "Day 7, 14 and 30 follow-ups are assigned, even though external outcomes remain pending.": "Day 30, 60 and 90 reporting is assigned, with external outcomes verified or marked as monitoring.",
}
for paragraph in doc.paragraphs:
    for old, new in paragraph_replacements.items():
        replace_paragraph_text(paragraph, old, new)
for table in doc.tables:
    for row in table.rows:
        for cell in row.cells:
            replacements = {
                "Sprint": "Program",
                "3 working days": "90 calendar days",
                "All controllable setup, assets, prospecting, citations, outreach and measurement tasks completed.": "The initial authority campaign, content promotion, outreach, partnerships and 90-day reporting cycle completed.",
                "Three-day output": "90-day output",
                "First 40 personalized pitches sent": "250-350 qualified pitches sent",
                "Existing fabricators and suppliers contacted": "Partner and supplier program active",
                "The three-day sprint can complete the off-page SEO execution package and launch outreach. It cannot guarantee that third-party publishers will add backlinks, that Google will recrawl them, or that rankings will improve within three days. These are external outcomes monitored after launch.": "The 90-day program completes the initial off-page SEO campaign, including content promotion, outreach, partnerships and reporting. Third-party publication, Google processing and ranking movement are verified as outcomes and cannot be guaranteed.",
                "Approve this sprint as completion of the initial off-page SEO implementation. Report acquired backlinks, referral traffic, indexed mentions and ranking changes separately as post-sprint outcomes.": "Approve this 90-day program as the initial off-page SEO campaign. Report acquired backlinks, referral traffic, indexed mentions and ranking changes using verified evidence.",
            }
            for old, new in replacements.items():
                if old in cell.text:
                    cell.text = cell.text.replace(old, new)
                    for p in cell.paragraphs:
                        for r in p.runs:
                            set_run(r, size=8.3, bold=(cell._tc.getparent().index(cell._tc) == 0), color=INK)

# Restore white text for real table headers after cell replacements.
for table in doc.tables:
    if len(table.columns) < 2:
        continue
    for cell in table.rows[0].cells:
        for paragraph in cell.paragraphs:
            for run in paragraph.runs:
                set_run(run, size=8.5, bold=True, color=WHITE)

# Remove the earlier source appendix; a fuller reference appendix is added last.
for paragraph in list(doc.paragraphs):
    if paragraph.text.strip() == "Authoritative policy references":
        paragraph._element.getparent().remove(paragraph._element)
for table in list(doc.tables):
    if table.rows and table.cell(0, 0).text.strip() == "Reference" and "Official URL" in table.cell(0, 1).text:
        table._element.getparent().remove(table._element)
    elif table.cell(0, 0).text.strip().startswith("Final status wording"):
        table._element.getparent().remove(table._element)

page_break(doc)
section_heading(doc, "07", "90-day roadmap")
add_callout(doc, "Campaign completion window", "The initial off-page SEO program runs for 90 days. The first three days launch the system; days 4-90 produce, promote, follow up, verify and report. Rankings remain an outcome measured through Search Console and GA4, not a guaranteed deliverable.", fill=GREEN_LIGHT, accent=GREEN_2)
add_matrix(doc, ["Phase", "Timing", "Primary objective", "Required output"], [
    ("Launch", "Days 1-3", "Baseline, assets, prospects and first outreach", "Tracker live; 100 prospects; 40 pitches"),
    ("Foundation", "Days 4-30", "Citations, reclamation, first digital PR and partners", "10-15 quality domains; one campaign"),
    ("Authority", "Days 31-60", "Expert contributions, city reports and link-gap outreach", "8-15 additional domains; partner stories"),
    ("Scale", "Days 61-90", "Second PR campaign, optimization and final reporting", "25-40 total qualified new domains"),
], [1500, 1400, 3300, 3160])

add_text(doc, "Days 4-30 - Foundation", style="Heading 2", bold=True, color=GREEN_2, size=13)
for item in [
    "Publish the first Pakistan construction-cost asset and complete its promotion package.",
    "Send 80-120 personalized pitches across publishers, partners and reclamation targets.",
    "Correct or submit 10-20 legitimate brand citations with consistent entity information.",
    "Activate existing fabricators, suppliers, architects and contractors for voluntary partnerships.",
    "Verify every acquired mention and record placement context, destination and referral activity.",
]:
    add_bullet(doc, item)
add_text(doc, "Days 31-60 - Authority", style="Heading 2", bold=True, color=GREEN_2, size=13)
for item in [
    "Publish one city-level cost report and one partner or homeowner case study.",
    "Pitch expert commentary to construction, property, business and architecture publications.",
    "Work the competitor link gap and prioritize domains linking to multiple relevant competitors.",
    "Review response quality, improve subject lines and replace weak prospect categories.",
]:
    add_bullet(doc, item)
add_text(doc, "Days 61-90 - Scale", style="Heading 2", bold=True, color=GREEN_2, size=13)
for item in [
    "Launch the second data-led digital PR campaign.",
    "Refresh the best-performing asset and expand it with new city or category data.",
    "Audit acquired and lost links, referral conversions and branded/non-branded search movement.",
    "Deliver the 90-day report and approve the next quarterly authority backlog.",
]:
    add_bullet(doc, item)

page_break(doc)
section_heading(doc, "08", "Complete off-page workstreams")
add_matrix(doc, ["Workstream", "Execution standard", "90-day evidence"], [
    ("Backlink acquisition", "Editorially relevant links earned through useful resources and relationships", "Live source URL, target URL and context"),
    ("Digital PR", "Original construction data with methodology, charts and expert interpretation", "Coverage, mentions, links and referral sessions"),
    ("Partner authority", "Fabricator, supplier, architect and contractor collaboration", "Partner pages, case studies and joint resources"),
    ("Citation consistency", "Accurate brand name, URL, contact and description on legitimate platforms", "Verified profile or submission record"),
    ("Brand reclamation", "Convert valid unlinked mentions and repair obsolete URLs", "Before/after source evidence"),
    ("Expert contributions", "Unique commentary written for the publication's audience", "Published author/expert attribution"),
    ("Reviews/reputation", "Genuine, non-incentivized feedback and timely responses", "Review log and response status"),
    ("Community visibility", "Helpful participation before promotion; no automated comments", "Referral traffic and relevant discussions"),
    ("Social amplification", "Distribute assets to reach journalists, partners and homeowners", "Campaign reach and assisted visits"),
], [2350, 4310, 2700])

add_text(doc, "Recommended linkable asset portfolio", style="Heading 2", bold=True, color=GREEN_2, size=13)
add_matrix(doc, ["Asset", "Audience", "Link reason", "Cadence"], [
    ("Pakistan Construction Cost Index", "Media, property, professionals", "Original cost trends and methodology", "Quarterly"),
    ("Material Price Tracker", "Suppliers, builders, homeowners", "Current reference data", "Monthly"),
    ("City Cost Reports", "Local media and homeowners", "Location-specific planning insight", "1-2 monthly"),
    ("Calculator methodology", "Analysts, architects, universities", "Transparent calculation framework", "Quarterly review"),
    ("Project case studies", "Partners and prospective users", "Verified real-world outcomes", "Monthly"),
    ("Planning toolkits", "Homeowners and communities", "Reusable checklists/templates", "Quarterly"),
], [2300, 2450, 3210, 1400])

page_break(doc)
section_heading(doc, "09", "Prospecting and outreach operating procedure")
add_text(doc, "Qualification gate", style="Heading 2", bold=True, color=GREEN_2, size=13)
for item in [
    "The website is relevant to construction, property, architecture, suppliers or homeowners.",
    "The site publishes original content, has real authors and maintains recent pages.",
    "The proposed Get Estimates resource solves a real reader need on a specific page.",
    "The opportunity does not depend on a paid followed link, private network or forced anchor.",
    "The destination page is the single most relevant canonical Get Estimates URL.",
]:
    add_bullet(doc, item)

add_matrix(doc, ["Stage", "Required action", "Exit condition"], [
    ("Research", "Find page, author/editor and relevant Get Estimates resource", "Evidence recorded"),
    ("Score", "Apply the 100-point quality framework", "Score at least 70"),
    ("Personalize", "Reference a specific article and reader benefit", "No generic placeholders"),
    ("Send", "Use the correct contact and one destination URL", "Sent date logged"),
    ("Follow up", "One value-adding follow-up, then one final message", "Sequence closed or replied"),
    ("Verify", "Open the live page and check destination/context", "Acquired link confirmed"),
    ("Measure", "Track referral sessions, conversions and search evidence", "Monthly report updated"),
], [1600, 5100, 2660])

add_text(doc, "Anchor-text policy", style="Heading 2", bold=True, color=GREEN_2, size=13)
for item in [
    "Prefer branded anchors such as Get Estimates, GetEstimates.pk and the plain website URL.",
    "Allow natural descriptive anchors chosen by the publisher.",
    "Never demand repeated exact-match commercial keywords.",
    "Paid or sponsored placements must use the appropriate sponsored or nofollow qualification.",
]:
    add_bullet(doc, item)
add_callout(doc, "Automatic rejection", "Reject private blog networks, automated link packages, bulk low-quality directories, hidden links, hacked placements, irrelevant domains, guaranteed authority links and excessive reciprocal schemes.", fill=CREAM, accent=AMBER)

page_break(doc)
section_heading(doc, "10", "Targets, measurement and reporting")
add_text(doc, "Ninety-day operational targets", style="Heading 2", bold=True, color=GREEN_2, size=13)
add_matrix(doc, ["KPI", "Target", "Measurement source", "Interpretation"], [
    ("Qualified new referring domains", "25-40", "Search Console plus backlink tool", "Quality and relevance first"),
    ("Strong editorial links", "8-12", "Verified source pages", "Original in-content coverage"),
    ("Partner links/mentions", "8-15", "Partner tracker", "Real collaboration"),
    ("Citations corrected/submitted", "10-20", "Citation log", "Entity consistency"),
    ("Unlinked mentions converted", "5-10", "Reclamation log", "Existing demand captured"),
    ("Digital PR campaigns", "2", "Campaign records", "Original data-led stories"),
    ("Linkable resources", "3-5", "Published canonical URLs", "Useful and promotable"),
    ("Qualified prospects", "250-350", "Outreach tracker", "Score at least 70"),
    ("Positive response rate", "8-15%", "Replies / delivered outreach", "Improve by segment"),
    ("Manipulated links", "0", "Monthly quality audit", "Non-negotiable"),
], [2500, 1350, 2700, 2810])

add_text(doc, "Weekly dashboard", style="Heading 2", bold=True, color=GREEN_2, size=13)
for item in [
    "Prospects researched, approved and rejected",
    "Pitches sent, replies, positive replies and follow-ups due",
    "Links and mentions verified, lost or awaiting publication",
    "Average prospect score and strongest converting segment",
]:
    add_bullet(doc, item)
add_text(doc, "Monthly management dashboard", style="Heading 2", bold=True, color=GREEN_2, size=13)
for item in [
    "New and lost referring domains; top linked pages; anchor context",
    "Referral sessions, engagement, estimate requests and assisted conversions",
    "Branded and non-branded Search Console impressions, clicks, CTR and position",
    "Campaign cost, cost per verified link and cost per organic lead",
    "Quality risks, removed placements and next-month decisions",
]:
    add_bullet(doc, item)
add_callout(doc, "Evidence rule", "A sent email is outreach, a positive reply is an opportunity, and a published page with a verified destination is an acquired link. Report each stage separately.", fill=GREEN_LIGHT, accent=GREEN_2)

page_break(doc)
section_heading(doc, "11", "Ownership, governance and risk")
add_matrix(doc, ["Role", "Accountability", "Required approval"], [
    ("Project Manager", "Priorities, partner approvals, monthly decisions", "Campaign and budget"),
    ("SEO Lead", "Strategy, qualification, monitoring and reporting", "Target pages and standards"),
    ("Outreach Specialist", "Research, personalization, sends and follow-ups", "Prospect score at least 70"),
    ("Content/Data Lead", "Reports, calculators, studies and case studies", "Accuracy and methodology"),
    ("Construction Expert", "Validate technical claims and cost interpretation", "Public expert statements"),
    ("Design Lead", "Charts, media assets and share graphics", "Brand consistency"),
    ("Analytics Owner", "GA4, Search Console and conversion evidence", "Monthly dashboard"),
    ("Partner Manager", "Fabricator and supplier relationships", "Joint publication terms"),
], [2200, 4900, 2260])

add_text(doc, "Risk controls", style="Heading 2", bold=True, color=GREEN_2, size=13)
add_matrix(doc, ["Risk", "Prevention", "Response"], [
    ("Paid followed link", "No ranking-credit purchases", "Reject or request sponsored/nofollow"),
    ("Low-quality network", "Manual domain review and score", "Remove from prospect list"),
    ("Incorrect construction data", "Methodology and expert approval", "Correct publicly and update asset"),
    ("Spammy anchors", "Natural/branded anchor policy", "Request correction if material"),
    ("Incentivized reviews", "No rewards for positive sentiment", "Stop campaign and remediate"),
    ("Over-reporting", "Verify live source and destination", "Correct dashboard status"),
], [2500, 3800, 3060])
add_callout(doc, "Google Business Profile boundary", "Use a Get Estimates Business Profile only if the business makes eligible in-person customer contact. Do not create profiles for an online-only or lead-generation operation. Eligible individual fabricators should manage their own compliant profiles.", fill=CREAM, accent=AMBER)

page_break(doc)
top_guard = doc.add_paragraph()
top_guard.paragraph_format.space_before = Pt(0)
top_guard.paragraph_format.space_after = Pt(5)
top_guard.paragraph_format.line_spacing = Pt(2)
section_heading(doc, "12", "Final 90-day acceptance checklist")
acceptance = [
    "Baseline and competitor link-gap analysis completed",
    "At least 250 qualified prospects scored and recorded",
    "At least three original linkable resources published",
    "Two digital PR campaigns launched",
    "All legitimate citation and reclamation actions documented",
    "Partner activation program executed",
    "Every reported backlink manually verified",
    "No prohibited or manipulative tactics used",
    "Day 30, 60 and 90 reports delivered",
    "Referral, conversion and Search Console outcomes documented",
    "Lost and suspicious links reviewed",
    "Next-quarter authority backlog approved",
]
for item in acceptance:
    add_bullet(doc, f"[ ] {item}")

add_text(doc, "Completion status language", style="Heading 2", bold=True, color=GREEN_2, size=13)
add_matrix(doc, ["Status", "Meaning", "Use when"], [
    ("Complete", "The required action and acceptance evidence exist", "The team-controlled deliverable is finished"),
    ("Verified", "The external page, link or metric was independently checked", "Live evidence is available"),
    ("Monitoring", "Third-party or Google processing is still developing", "Outcome needs more time"),
    ("Blocked", "Access, approval, data or third-party action is missing", "No safe progress is possible"),
], [1700, 4260, 3400])
add_callout(doc, "Final project statement", "After all checklist items pass: Initial 90-day off-page SEO campaign - COMPLETE. Backlink durability, referral growth, Google processing and ranking improvement - VERIFIED where evidence exists and otherwise MONITORING.", fill=GREEN_LIGHT, accent=GREEN_2)

add_text(doc, "Authoritative policy references", style="Heading 2", bold=True, color=GREEN_2, size=13)
add_matrix(doc, ["Reference", "Official URL"], [
    ("Google Search Essentials", "developers.google.com/search/docs/essentials"),
    ("Google spam policies", "developers.google.com/search/docs/essentials/spam-policies"),
    ("Link qualification", "developers.google.com/search/docs/crawling-indexing/qualify-outbound-links"),
    ("Search Console Links report", "support.google.com/webmasters/answer/9049606"),
    ("Business Profile eligibility", "support.google.com/business/answer/7039811"),
    ("Review guidance", "support.google.com/business/answer/3474122"),
], [3000, 6360])

doc.core_properties.title = "Get Estimates - Complete Off-Page SEO Plan"
doc.core_properties.subject = "Complete 90-day off-page SEO campaign plan"
doc.core_properties.author = "Get Estimates"
doc.core_properties.keywords = "off-page SEO, backlinks, digital PR, outreach, partnerships, Get Estimates"
OUT.parent.mkdir(parents=True, exist_ok=True)
doc.save(OUT)
print(OUT)
